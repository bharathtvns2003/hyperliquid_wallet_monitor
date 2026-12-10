import 'dart:async';
import 'dart:math';

import 'package:wallet_monitor/core/config/entities/wallet_info.dart';
import 'package:wallet_monitor/core/hyperliquid/errors/api_error.dart';
import 'package:wallet_monitor/core/hyperliquid/errors/api_exception.dart';
import 'package:wallet_monitor/core/hyperliquid/models/fetch_result.dart';
import 'package:wallet_monitor/core/hyperliquid/models/parsed_fills.dart';
import 'package:wallet_monitor/features/trades/data/models/page_result.dart';
import 'package:wallet_monitor/features/trades/data/sources/fills_pager.dart';
import 'package:wallet_monitor/features/trades/data/sources/fills_remote.dart';
import 'package:wallet_monitor/features/trades/data/stores/fill_buffer.dart';
import 'package:wallet_monitor/features/trades/data/stores/sync_gaps.dart';
import 'package:wallet_monitor/features/trades/domain/entities/feed_snapshot.dart';
import 'package:wallet_monitor/features/trades/domain/entities/feed_timings.dart';
import 'package:wallet_monitor/features/trades/domain/entities/gap_reason.dart';
import 'package:wallet_monitor/features/trades/domain/entities/history_status.dart';
import 'package:wallet_monitor/features/trades/domain/entities/older_fills_error.dart';
import 'package:wallet_monitor/features/trades/domain/entities/sync_gap.dart';
import 'package:wallet_monitor/features/trades/domain/entities/sync_status.dart';

// On screen we can hold the API's full history. Off screen, a recent window.
const int kViewedRetention = 10000;
const int kIdleRetention = 2000;

const Duration _flushInterval = Duration(milliseconds: 150);
const int _minHistoryWindowMs = 1000;
const int _maxHistoryWindowMs = 7 * 86400 * 1000;
// One Load older call: at most this many userFillsByTime requests
// (~120 weight each when full), and at most this many pages walked forward
// to finish a window once its density is known.
const int _olderMaxRequests = 8;
const int _olderWalkPages = 4;

// One wallet's fills, merged from the socket and the REST API.
// _coveredFrom..now is complete except for _gaps. Times include
// spot/HIP-3 fills, because page limits count those too.
// Status changes publish on the next microtask; live fills are throttled,
// so a burst of them is one snapshot.
class WalletFeedRepository {
  WalletFeedRepository({required this.wallet, required FillsRemote remote})
    : _remote = remote,
      _pager = FillsPager(remote, wallet.address);

  final WalletInfo wallet;
  final FillsRemote _remote;
  final FillsPager _pager;

  final _snapshots = StreamController<FeedSnapshot>.broadcast();
  FeedSnapshot _current = const FeedSnapshot();

  final _buffer = FillBuffer();
  final _gaps = SyncGaps();

  HistoryStatus _historyStatus = HistoryStatus.notLoaded;
  ApiException? _historyError;
  bool _reachedStart = false;
  bool _loadingOlder = false;
  OlderFillsError? _olderError;
  SyncStatus _syncStatus = SyncStatus.waiting;
  int _malformed = 0;
  bool _refreshing = false;
  ApiException? _refreshError;

  int? _coveredFrom;
  int? _coveredThrough;
  int? _snapshotConnId;
  int? _snapshotOldest;
  bool _snapshotSeen = false;

  int _viewers = 0;

  // Bump this to drop in-flight requests (pause, sign-out, leaving the screen).
  int _gen = 0;
  int _olderGen = 0;
  // Bumped when the last screen leaves: drops a latest-page load or refresh
  // that only that screen wanted.
  int _viewGen = 0;
  // Completed when the last screen leaves, so FillsRemote can abort the
  // request unless a gap recovery joined it.
  Completer<void>? _viewLeft;
  Timer? _flushTimer;
  bool _publishScheduled = false;
  bool _disposed = false;
  // Snapshot/history recoveries run one at a time so gaps don't race.
  Future<void> _recoveryChain = Future<void>.value();

  FeedTimings _timings = const FeedTimings();

  Stream<FeedSnapshot> get snapshots => _snapshots.stream;
  FeedSnapshot get current => _current;
  FeedTimings get timings => _timings;
  bool get isDisposed => _disposed;

  int get _retention => _viewers > 0 ? kViewedRetention : kIdleRetention;

  // A screen is showing this wallet. Loads history the first time.
  Future<void> attach() async {
    _viewers++;
    _viewLeft ??= Completer<void>();
    if (_historyStatus == HistoryStatus.notLoaded ||
        _historyStatus == HistoryStatus.error) {
      await loadHistory();
    }
  }

  void detach() {
    _viewers = max(0, _viewers - 1);
    if (_viewers == 0) {
      _olderGen++;
      _loadingOlder = false;
      _olderError = null;
      _abandonViewedFetch();
      _trim();
      _flush();
    }
  }

  // The latest-page load and refresh exist for the screen. Without one, stop
  // waiting on them; the next visit loads again.
  void _abandonViewedFetch() {
    final left = _viewLeft;
    _viewLeft = null;
    if (left == null) return;
    _viewGen++;
    left.complete();
    if (_historyStatus == HistoryStatus.loading) {
      _historyStatus = HistoryStatus.notLoaded;
    }
    _refreshing = false;
  }

  Future<FetchResult> _latestPage() =>
      _remote.userFills(wallet.address, abandon: _viewLeft?.future);

  void socketDown() {
    _snapshotConnId = null;
    _snapshotOldest = null;
    if (_syncStatus != SyncStatus.recovering) _syncStatus = SyncStatus.waiting;
    _flush();
  }

  Future<void> onSnapshot(ParsedFills p, int connectionId) async {
    if (_disposed) return;
    _snapshotConnId = connectionId;
    _snapshotOldest = p.rawOldest;
    _snapshotSeen = true;
    _noteRedelivered(p.malformed);
    final sOldest = p.rawOldest;
    final through = _coveredThrough;
    final contiguous = through == null || sOldest == null || through >= sOldest;

    // Set when a reset below would drop a failed history load, and its Retry.
    var reload = false;
    if (!contiguous) {
      if (_historyStatus == HistoryStatus.loaded && _viewers > 0) {
        _buffer.enqueue(p.inScope);
        _advanceThrough(p.rawNewest);
        _flush();
        await _recover(through, sOldest);
        return;
      }
      // Nothing loaded to patch. Drop the hole and refetch: now if the wallet
      // is on screen, otherwise when it opens.
      reload = _viewers > 0 && _historyStatus == HistoryStatus.error;
      _resetData();
    }
    _buffer.enqueue(p.inScope);
    if (_coveredFrom == null || (sOldest != null && sOldest < _coveredFrom!)) {
      _coveredFrom = sOldest;
    }
    _advanceThrough(p.rawNewest);
    if (_syncStatus != SyncStatus.recovering) _syncStatus = SyncStatus.live;
    _flush();
    if (reload) await loadHistory();
    // Only resume gaps cut off by pause. Permanent failures stay until the
    // user taps Retry — reconnect must not burn REST weight on them.
    if (_viewers > 0 && _gaps.hasInterrupted) {
      await retryGaps(interruptedOnly: true);
    }
  }

  void onLive(ParsedFills p, int connectionId) {
    if (_disposed || connectionId != _snapshotConnId) return;
    _malformed += p.malformed;
    _buffer.enqueue(p.inScope);
    _advanceThrough(p.rawNewest);
    _flush(throttled: true);
  }

  Future<void> loadHistory() async {
    if (_disposed || _historyStatus == HistoryStatus.loading || _refreshing) {
      return;
    }
    final gen = _gen;
    final viewGen = _viewGen;
    _historyStatus = HistoryStatus.loading;
    _historyError = null;
    _refreshError = null;
    _flush();
    try {
      final r = await _latestPage();
      if (gen != _gen || viewGen != _viewGen || _disposed) return;
      _applyHistoryPage(r);
      _flush();
      // Hole between this response and the live snapshot.
      final sOldest = _snapshotOldest;
      final newest = r.fills.rawNewest;
      if (sOldest != null && newest != null && newest < sOldest) {
        await _recover(newest, sOldest);
      }
    } on ApiException catch (e) {
      if (gen != _gen || viewGen != _viewGen || _disposed) return;
      _historyStatus = HistoryStatus.error;
      _historyError = e;
      _flush();
    }
  }

  // Pull the latest page again. Keeps on-screen fills if the request fails.
  Future<void> refreshHistory() async {
    if (_disposed || _refreshing || _historyStatus == HistoryStatus.loading) {
      return;
    }
    if (_historyStatus != HistoryStatus.loaded) {
      await loadHistory();
      return;
    }
    final gen = _gen;
    final viewGen = _viewGen;
    _refreshing = true;
    _refreshError = null;
    _flush();
    try {
      final r = await _latestPage();
      if (gen != _gen || viewGen != _viewGen || _disposed) return;
      _applyHistoryPage(r);
      _refreshing = false;
      _refreshError = null;
      _flush();
      final sOldest = _snapshotOldest;
      final newest = r.fills.rawNewest;
      if (sOldest != null && newest != null && newest < sOldest) {
        await _recover(newest, sOldest);
      }
    } on ApiException catch (e) {
      if (gen != _gen || viewGen != _viewGen || _disposed) return;
      // Keep _historyStatus.loaded and the buffer intact.
      _refreshing = false;
      _refreshError = e;
      _flush();
    }
  }

  void clearRefreshError() {
    if (_refreshError == null) return;
    _refreshError = null;
    _flush();
  }

  void _applyHistoryPage(FetchResult r) {
    final p = r.fills;
    _noteRedelivered(p.malformed);
    final full = p.rawCount >= kFillsPageLimit;
    // More than a page since our older data, so it doesn't connect.
    // Keep only what this response covers.
    if (full &&
        _coveredThrough != null &&
        p.rawOldest != null &&
        _coveredThrough! < p.rawOldest!) {
      _resetData();
    }
    _buffer.enqueue(p.inScope);
    _historyStatus = HistoryStatus.loaded;
    _historyError = null;
    _reachedStart = !full;
    if (p.rawOldest != null &&
        (_coveredFrom == null || p.rawOldest! < _coveredFrom!)) {
      _coveredFrom = p.rawOldest;
    }
    _advanceThrough(p.rawNewest);
    _timings = FeedTimings(
      historyNetworkMs: r.networkMs,
      historyParseMs: r.parseMs,
      historyAppliedAtMs: DateTime.now().millisecondsSinceEpoch,
    );
  }

  // (from, to). Record the gap first so a failed recovery isn't shown as synced.
  // Concurrent callers share one chain so two snapshots cannot interleave.
  Future<void> _recover(int from, int to) {
    final gen = _gen;
    final run = _recoveryChain.then((_) async {
      if (_disposed) return;
      if (gen == _gen) return _runRecover(from, to);
      // Paused while queued. Remember the hole for the next snapshot.
      _gaps.add(SyncGap(from, to, GapReason.interrupted));
      _flush();
    });
    _recoveryChain = run.catchError((Object _) {});
    return run;
  }

  Future<void> _runRecover(int from, int to) async {
    if (_disposed) return;
    final gen = _gen;
    // Narrowed as pages land, so a failure is recorded against what is left.
    var gap = SyncGap(from, to, GapReason.recovering);
    _gaps.add(gap);
    _syncStatus = SyncStatus.recovering;
    _flush();
    try {
      // Usually one request: the latest page reaches back past the gap.
      var r = await _remote.userFills(wallet.address);
      // A page we joined mid-flight may predate the end of the gap.
      if (gen == _gen && (r.fills.rawNewest ?? to) < to) {
        r = await _remote.userFills(wallet.address);
      }
      if (gen != _gen || _disposed) return;
      final p = r.fills;
      _buffer.enqueue(p.inScope);
      _advanceThrough(p.rawNewest);
      final latestOldest = p.rawOldest;
      if (p.rawCount < kFillsPageLimit ||
          latestOldest == null ||
          latestOldest <= from) {
        _gaps.remove(gap);
      } else {
        final narrowed = SyncGap(from, latestOldest, GapReason.recovering);
        _gaps.replace(gap, narrowed);
        gap = narrowed;
        await _fillGap(gap, gen, maxPages: 2);
      }
    } catch (e) {
      // Any failure, expected or not, must end the "recovering" state.
      if (gen != _gen || _disposed) return;
      _gaps.replace(gap, _failed(gap, e));
    }
    if (gen != _gen || _disposed) return;
    _syncStatus = _snapshotConnId != null
        ? SyncStatus.live
        : SyncStatus.waiting;
    _flush();
  }

  SyncGap _failed(SyncGap gap, Object e) => SyncGap(
    gap.from,
    gap.to,
    GapReason.couldNotRecover,
    error: e is ApiException ? e : const ApiException(ApiError.unreachable),
  );

  Future<void> _fillGap(SyncGap gap, int gen, {required int maxPages}) async {
    final res = await _page(
      start: gap.from,
      end: gap.to,
      gen: gen,
      maxPages: maxPages,
    );
    if (res == null) return;
    _buffer.enqueue(res.fills);
    // We hold a fill at gap.from and startTime is inclusive, so a response
    // that begins later means the API no longer reaches back that far.
    final oldest = res.rawOldest;
    final lost = oldest == null || oldest > gap.from;
    final rest = res.complete
        ? null
        : SyncGap(
            res.reachedTime ?? gap.from,
            gap.to,
            GapReason.tooManyToRecover,
          );
    if (lost) {
      _gaps.replace(
        gap,
        SyncGap(
          gap.from,
          min(oldest ?? gap.to, gap.to),
          GapReason.noLongerAvailable,
        ),
      );
      if (rest != null) _gaps.add(rest);
    } else if (rest != null) {
      _gaps.replace(gap, rest);
    } else {
      _gaps.remove(gap);
    }
  }

  Future<void> retryGaps({bool interruptedOnly = false}) async {
    if (_disposed ||
        _syncStatus == SyncStatus.recovering ||
        !_gaps.hasRetryable) {
      return;
    }
    if (interruptedOnly && !_gaps.hasInterrupted) return;
    final gen = _gen;
    _syncStatus = SyncStatus.recovering;
    _flush();
    for (final gap in _gaps.snapshot()) {
      if (interruptedOnly && gap.reason != GapReason.interrupted) continue;
      if (!gap.canRetry) continue;
      try {
        await _fillGap(gap, gen, maxPages: 3);
      } catch (e) {
        if (gen != _gen || _disposed) return;
        _gaps.replace(gap, _failed(gap, e));
        break;
      }
      if (gen != _gen || _disposed) return;
    }
    _syncStatus = _snapshotConnId != null
        ? SyncStatus.live
        : SyncStatus.waiting;
    _flush();
  }

  // userFillsByTime returns the *oldest* 2000 in [start, end], not the newest.
  // Window ends at our oldest fill, sized from how dense the book is.
  // Each try fetches one page first. Complete: done. Full but short of `end`:
  // that page measures the real density. If the rest fits in the page budget
  // we keep walking and keep everything; otherwise only that one page is
  // thrown out and the window is resized from the measured density.
  // Empty windows get wider. A last probe of [0, end] finds the API's start
  // (only the latest 10k fills exist). At most _olderMaxRequests per call, so
  // one tap can't drain the shared REST weight budget.
  Future<void> loadOlder() async {
    if (_disposed || _loadingOlder || _reachedStart) return;
    if (_buffer.fills.length >= kViewedRetention) return;
    if (_historyStatus != HistoryStatus.loaded) return;
    final end = _coveredFrom;
    if (end == null) {
      _reachedStart = true;
      _flush();
      return;
    }
    final gen = _gen;
    final olderGen = ++_olderGen;
    bool stale() => gen != _gen || olderGen != _olderGen || _disposed;
    _loadingOlder = true;
    _olderError = null;
    _flush();
    try {
      var window = _estimateWindowMs();
      var emptyTries = 0;
      var requests = 0;
      var settled = false;
      while (!settled && requests < _olderMaxRequests) {
        final probeStart = emptyTries >= 3;
        final start = probeStart ? 0 : max(0, end - window);
        requests++;
        var res = await _page(
          start: start,
          end: end,
          gen: gen,
          maxPages: 1,
          stale: stale,
        );
        if (res == null || stale()) return;
        final older = res.rawOldest != null && res.rawOldest! < end;
        if (!older) {
          if (start == 0) {
            _reachedStart = true;
            settled = true;
            break;
          }
          emptyTries++;
          window = min(window * 8, _maxHistoryWindowMs);
          continue;
        }
        if (!res.complete) {
          final first = res;
          final reached = first.reachedTime ?? start;
          final oldest = first.rawOldest!;
          // Fills per ms in what the page covered (a page is full: 2000).
          final density = kFillsPageLimit / max(1, reached - oldest);
          final pagesLeft = _olderMaxRequests - requests;
          final need = ((end - reached) * density / kFillsPageLimit).ceil();
          if (need > 0 && need <= min(pagesLeft, _olderWalkPages)) {
            final rest = await _page(
              start: reached,
              end: end,
              gen: gen,
              maxPages: need + 1,
              stale: stale,
            );
            if (rest == null || stale()) return;
            requests += need + 1;
            res = PageResult(
              [...first.fills, ...rest.fills],
              oldest,
              rest.reachedTime,
              complete: rest.complete,
              malformed: 0, // _page already counted both
            );
          }
        }
        if (res.complete) {
          _buffer.enqueue(res.fills.where((f) => f.time <= end));
          _coveredFrom = probeStart ? res.rawOldest : start;
          settled = true;
          break;
        }
        if (window <= _minHistoryWindowMs) {
          _olderError = const OlderFillsError();
          settled = true;
          break;
        }
        // Size the next window for ~1500 fills at the density just measured.
        final reached = res.reachedTime ?? start;
        final measured = kFillsPageLimit / max(1, reached - res.rawOldest!);
        window = (1500 / measured).round().clamp(
          _minHistoryWindowMs,
          max(_minHistoryWindowMs, window ~/ 2),
        );
      }
      if (!settled) _olderError = const OlderFillsError();
    } on ApiException catch (e) {
      if (stale()) return;
      _olderError = OlderFillsError(e);
    }
    if (stale()) return;
    _loadingOlder = false;
    _flush();
  }

  int _estimateWindowMs() {
    final list = _buffer.fills;
    if (list.length >= 2) {
      final span = list.first.time - list.last.time;
      if (span > 0) {
        final perFill = span / list.length;
        return (perFill * 1500).round().clamp(60 * 1000, _maxHistoryWindowMs);
      }
    }
    return 3600 * 1000;
  }

  Future<PageResult?> _page({
    required int start,
    required int end,
    required int gen,
    required int maxPages,
    bool Function()? stale,
  }) async {
    final res = await _pager.forward(
      start,
      end,
      maxPages: maxPages,
      stale: stale ?? () => gen != _gen || _disposed,
    );
    if (res != null) _noteRedelivered(res.malformed);
    return res;
  }

  // Drop in-flight work. Keep coverage and any gap so the next snapshot can recover.
  void pause() {
    _gen++;
    _olderGen++;
    _loadingOlder = false;
    _refreshing = false;
    _flushTimer?.cancel();
    _flushTimer = null;
    if (_historyStatus == HistoryStatus.loading) {
      _historyStatus = HistoryStatus.notLoaded;
    }
    _gaps.markInterrupted();
    _syncStatus = SyncStatus.waiting;
    socketDown();
  }

  // A wallet on screen refetches its latest page: fills made while we were
  // backgrounded show up without waiting for the socket. Unviewed wallets
  // catch up from the reconnect snapshot instead, to save REST weight.
  // refreshHistory, not loadHistory: a failed request on resume keeps the
  // fills on screen (and Load older) instead of flipping to an error state.
  Future<void> resume() async {
    if (_viewers > 0) await refreshHistory();
  }

  // Snapshots and REST pages overlap, so adding their counts would count one
  // bad record again on every reconnect. Live fills arrive once and do add.
  void _noteRedelivered(int malformed) =>
      _malformed = max(_malformed, malformed);

  void _advanceThrough(int? rawNewest) {
    if (rawNewest == null) return;
    _coveredThrough = max(_coveredThrough ?? rawNewest, rawNewest);
  }

  void _resetData() {
    _buffer.clear();
    _gaps.clear();
    _coveredFrom = null;
    _coveredThrough = null;
    _historyStatus = HistoryStatus.notLoaded;
    _reachedStart = false;
  }

  void _trim() {
    final oldest = _buffer.trim(_retention);
    if (oldest == null) return;
    _coveredFrom = oldest;
    _reachedStart = false;
    _gaps.dropBefore(oldest);
  }

  void _flush({bool throttled = false}) {
    if (_disposed) return;
    if (throttled) {
      _flushTimer ??= Timer(_flushInterval, () {
        _flushTimer = null;
        _publish();
      });
      return;
    }
    _flushTimer?.cancel();
    _flushTimer = null;
    if (_publishScheduled) return;
    _publishScheduled = true;
    scheduleMicrotask(() {
      _publishScheduled = false;
      _publish();
    });
  }

  void _publish() {
    if (_disposed) return;
    if (_buffer.applyIncoming()) _trim();
    final next = FeedSnapshot(
      fills: _buffer.fills,
      version: _buffer.version,
      historyStatus: _historyStatus,
      historyError: _historyError,
      reachedStart: _reachedStart,
      atCapacity: _buffer.fills.length >= kViewedRetention,
      loadingOlder: _loadingOlder,
      olderError: _olderError,
      syncStatus: _syncStatus,
      gaps: _gaps.snapshot(),
      snapshotSeen: _snapshotSeen,
      malformedCount: _malformed,
      refreshing: _refreshing,
      refreshError: _refreshError,
    );
    if (next == _current) return;
    _current = next;
    _snapshots.add(next);
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _gen++;
    _flushTimer?.cancel();
    _buffer.clear();
    _snapshots.close();
  }
}
