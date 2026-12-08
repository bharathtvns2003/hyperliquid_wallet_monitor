import 'dart:async';
import 'dart:math';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../config/wallets.dart';
import '../../data/fill.dart';
import '../../data/hyperliquid_api.dart';

part 'wallet_feed_event.dart';
part 'wallet_feed_state.dart';

/// Memory bounds. While a wallet's feed is on screen it may hold up to the
/// API's own history depth; otherwise it keeps a recent window only.
const int kViewedRetention = 10000;
const int kIdleRetention = 2000;

const Duration _flushInterval = Duration(milliseconds: 150);

/// All known fills for one wallet with sync bookkeeping.
///
/// Coverage model: [_coveredFrom].."now" is believed complete, except for
/// recorded gaps. Times are raw exchange times over all fills (including
/// out-of-scope spot/HIP-3 fills) because API paging limits count those too.
///
/// Handlers mutate private bookkeeping and request a flush; the flush
/// handler is the only place that emits, so bursts of live fills are
/// coalesced into one state per [_flushInterval].
class WalletFeedBloc extends Bloc<WalletFeedEvent, WalletFeedState> {
  WalletFeedBloc({required this.wallet, required this._api})
    : super(const WalletFeedState()) {
    on<WalletFeedSnapshotReceived>(_onSnapshot);
    on<WalletFeedLiveReceived>(_onLive);
    on<WalletFeedSocketDown>((_, _) => _socketDown());
    on<WalletFeedPaused>((_, _) => _pause());
    on<WalletFeedResumed>(_onResumed);
    on<WalletFeedAttached>(_onAttached);
    on<WalletFeedDetached>((_, _) => _detach());
    on<WalletFeedHistoryRequested>((_, _) => _loadHistory());
    on<WalletFeedOlderRequested>((_, _) => _loadOlder());
    on<WalletFeedGapRetryRequested>((_, _) => _retryGaps());
    on<_WalletFeedFlushed>((_, emit) => emit(_buildState()));
  }

  final WalletInfo wallet;
  final HyperliquidApi _api;

  List<Fill> _fills = const [];
  final Set<String> _keys = {};
  final List<Fill> _incoming = [];
  int _version = 0;

  HistoryStatus _historyStatus = HistoryStatus.notLoaded;
  String? _historyError;
  bool _reachedStart = false;
  bool _loadingOlder = false;
  String? _olderError;
  SyncStatus _syncStatus = SyncStatus.waiting;
  final List<SyncGap> _gaps = [];
  int _malformed = 0;

  int? _coveredFrom;
  int? _coveredThrough;
  int? _snapshotConnId;
  int? _snapshotOldest;
  bool _snapshotSeen = false;

  int _viewers = 0;

  /// Bumped to invalidate in-flight requests (pause, sign-out, leaving the
  /// screen). Responses carrying an old generation are dropped.
  int _gen = 0;
  int _olderGen = 0;
  Timer? _flushTimer;

  /// Diagnostics for performance analysis (not UI state).
  int? lastHistoryNetworkMs;
  int? lastHistoryParseMs;
  int? historyAppliedAtMs;

  int get _retention => _viewers > 0 ? kViewedRetention : kIdleRetention;

  // ---------------------------------------------------------------------------
  // Viewer lifecycle

  Future<void> _onAttached(
    WalletFeedAttached event,
    Emitter<WalletFeedState> emit,
  ) async {
    _viewers++;
    if (_historyStatus == HistoryStatus.notLoaded ||
        _historyStatus == HistoryStatus.error) {
      await _loadHistory();
    }
  }

  void _detach() {
    _viewers = max(0, _viewers - 1);
    if (_viewers == 0) {
      _olderGen++;
      _loadingOlder = false;
      _olderError = null;
      _trim();
      _flush();
    }
  }

  // ---------------------------------------------------------------------------
  // Live stream

  void _socketDown() {
    _snapshotConnId = null;
    _snapshotOldest = null;
    if (_syncStatus != SyncStatus.recovering) _syncStatus = SyncStatus.waiting;
    _flush();
  }

  Future<void> _onSnapshot(
    WalletFeedSnapshotReceived event,
    Emitter<WalletFeedState> emit,
  ) async {
    final p = event.fills;
    _snapshotConnId = event.connectionId;
    _snapshotOldest = p.rawOldest;
    _snapshotSeen = true;
    _malformed += p.malformed;
    final sOldest = p.rawOldest;
    final through = _coveredThrough;
    final contiguous = through == null || sOldest == null || through >= sOldest;

    if (!contiguous) {
      if (_historyStatus == HistoryStatus.loaded && _viewers > 0) {
        _enqueue(p.inScope);
        _advanceThrough(p.rawNewest);
        _flush();
        await _recover(through, sOldest);
        return;
      }
      // Nobody is reading the older history; drop it rather than present a
      // hole. It is fetched again when the wallet is opened.
      _resetData();
    }
    _enqueue(p.inScope);
    if (_coveredFrom == null || (sOldest != null && sOldest < _coveredFrom!)) {
      _coveredFrom = sOldest;
    }
    _advanceThrough(p.rawNewest);
    if (_syncStatus != SyncStatus.recovering) _syncStatus = SyncStatus.live;
    _flush();
    if (_gaps.isNotEmpty && _viewers > 0) await _retryGaps();
  }

  void _onLive(WalletFeedLiveReceived event, Emitter<WalletFeedState> emit) {
    if (event.connectionId != _snapshotConnId) return;
    final p = event.fills;
    _malformed += p.malformed;
    _enqueue(p.inScope);
    _advanceThrough(p.rawNewest);
    _flush(throttled: true);
  }

  // ---------------------------------------------------------------------------
  // History

  Future<void> _loadHistory() async {
    if (isClosed || _historyStatus == HistoryStatus.loading) return;
    final gen = _gen;
    _historyStatus = HistoryStatus.loading;
    _historyError = null;
    _flush();
    try {
      final r = await _api.userFills(wallet.address);
      if (gen != _gen || isClosed) return;
      lastHistoryNetworkMs = r.networkMs;
      lastHistoryParseMs = r.parseMs;
      final p = r.fills;
      _malformed += p.malformed;
      final full = p.rawCount >= kFillsPageLimit;
      // If more than a page of fills happened since our older data, it is not
      // contiguous with this response; keep only what we can vouch for.
      if (full &&
          _coveredThrough != null &&
          p.rawOldest != null &&
          _coveredThrough! < p.rawOldest!) {
        _resetData();
      }
      _enqueue(p.inScope);
      _historyStatus = HistoryStatus.loaded;
      _reachedStart = !full;
      if (p.rawOldest != null &&
          (_coveredFrom == null || p.rawOldest! < _coveredFrom!)) {
        _coveredFrom = p.rawOldest;
      }
      _advanceThrough(p.rawNewest);
      historyAppliedAtMs = DateTime.now().millisecondsSinceEpoch;
      _flush();
      // A response older than the live snapshot leaves a hole between them.
      final sOldest = _snapshotOldest;
      if (sOldest != null && p.rawNewest != null && p.rawNewest! < sOldest) {
        await _recover(p.rawNewest!, sOldest);
      }
    } on ApiException catch (e) {
      if (gen != _gen || isClosed) return;
      _historyStatus = HistoryStatus.error;
      _historyError = e.message;
      _flush();
    }
  }

  /// Fetches missed fills in (from, to). Records the gap first so an
  /// interrupted or failed recovery is never presented as synchronized.
  Future<void> _recover(int from, int to) async {
    final gen = _gen;
    final gap = SyncGap(from, to, 'Recovering missed fills…');
    _gaps.add(gap);
    _syncStatus = SyncStatus.recovering;
    _flush();
    try {
      // Usually one request: the latest page reaches back past the gap.
      final r = await _api.userFills(wallet.address);
      if (gen != _gen || isClosed) return;
      final p = r.fills;
      _enqueue(p.inScope);
      _advanceThrough(p.rawNewest);
      final latestOldest = p.rawOldest;
      if (p.rawCount < kFillsPageLimit ||
          latestOldest == null ||
          latestOldest <= from) {
        _gaps.remove(gap);
      } else {
        final narrowed = SyncGap(
          from,
          latestOldest,
          'Recovering missed fills…',
        );
        _replaceGap(gap, narrowed);
        await _fillGap(narrowed, gen, maxPages: 2);
      }
    } on ApiException catch (e) {
      if (gen != _gen || isClosed) return;
      _replaceGap(
        gap,
        SyncGap(gap.from, gap.to, 'Could not recover: ${e.message}'),
      );
    }
    if (gen != _gen || isClosed) return;
    _syncStatus = _snapshotConnId != null
        ? SyncStatus.live
        : SyncStatus.waiting;
    _flush();
  }

  Future<void> _fillGap(SyncGap gap, int gen, {required int maxPages}) async {
    final res = await _forwardPaginate(gap.from, gap.to, gen, maxPages);
    if (res == null) return;
    _enqueue(res.fills);
    if (res.complete) {
      _gaps.remove(gap);
    } else {
      _replaceGap(
        gap,
        SyncGap(
          res.reachedTime ?? gap.from,
          gap.to,
          'Too many fills to recover within API limits',
        ),
      );
    }
  }

  void _replaceGap(SyncGap old, SyncGap replacement) {
    final idx = _gaps.indexOf(old);
    if (idx >= 0) {
      _gaps[idx] = replacement;
    } else {
      _gaps.add(replacement);
    }
  }

  Future<void> _retryGaps() async {
    if (isClosed || _syncStatus == SyncStatus.recovering || _gaps.isEmpty) {
      return;
    }
    final gen = _gen;
    _syncStatus = SyncStatus.recovering;
    _flush();
    for (final gap in List.of(_gaps)) {
      try {
        await _fillGap(gap, gen, maxPages: 3);
      } on ApiException catch (e) {
        if (gen != _gen || isClosed) return;
        _replaceGap(
          gap,
          SyncGap(gap.from, gap.to, 'Could not recover: ${e.message}'),
        );
        break;
      }
      if (gen != _gen || isClosed) return;
    }
    _syncStatus = _snapshotConnId != null
        ? SyncStatus.live
        : SyncStatus.waiting;
    _flush();
  }

  /// Loads fills older than the current window.
  ///
  /// userFillsByTime returns the *oldest* 2000 fills in [start, end], so we
  /// choose a window ending at the oldest fill we hold, sized from observed
  /// density, and page forward within it until the page is not full. Empty
  /// windows are widened; a final [0, end] probe detects the start of the
  /// API's available history (the 10000 most recent fills).
  Future<void> _loadOlder() async {
    if (isClosed || _loadingOlder || _reachedStart) return;
    if (_historyStatus != HistoryStatus.loaded) return;
    final end = _coveredFrom;
    if (end == null) {
      _reachedStart = true;
      _flush();
      return;
    }
    final gen = _gen;
    final olderGen = ++_olderGen;
    bool stale() => gen != _gen || olderGen != _olderGen || isClosed;
    _loadingOlder = true;
    _olderError = null;
    _flush();
    try {
      var window = _estimateWindowMs();
      for (var attempt = 0; attempt < 4; attempt++) {
        final start = attempt == 3 ? 0 : max(0, end - window);
        final res = await _forwardPaginate(start, end, gen, 5);
        if (res == null || stale()) return;
        final older = res.rawOldest != null && res.rawOldest! < end;
        if (older) {
          if (res.complete) {
            _enqueue(res.fills.where((f) => f.time <= end).toList());
            _coveredFrom = attempt == 3 ? res.rawOldest : start;
          } else {
            // Paging did not reach `end`, so the window is not contiguous
            // with our data; discard it rather than show a hidden hole.
            _olderError = 'Too many fills in this range; try again';
          }
          break;
        }
        if (start == 0) {
          _reachedStart = true;
          break;
        }
        window *= 8;
      }
    } on ApiException catch (e) {
      if (stale()) return;
      _olderError = e.message;
    }
    if (stale()) return;
    _loadingOlder = false;
    _flush();
  }

  int _estimateWindowMs() {
    final list = _fills;
    if (list.length >= 2) {
      final span = list.first.time - list.last.time;
      if (span > 0) {
        final perFill = span / list.length;
        return (perFill * 1500).round().clamp(60 * 1000, 7 * 86400 * 1000);
      }
    }
    return 3600 * 1000;
  }

  Future<_PageResult?> _forwardPaginate(
    int start,
    int end,
    int gen,
    int maxPages,
  ) async {
    final fills = <Fill>[];
    int? oldest;
    int? reached;
    var cursor = start;
    for (var page = 0; page < maxPages; page++) {
      final r = await _api.userFillsByTime(
        wallet.address,
        startTime: cursor,
        endTime: end,
      );
      if (gen != _gen || isClosed) return null;
      final p = r.fills;
      _malformed += p.malformed;
      fills.addAll(p.inScope);
      if (p.rawOldest != null && (oldest == null || p.rawOldest! < oldest)) {
        oldest = p.rawOldest;
      }
      if (p.rawNewest != null) reached = p.rawNewest;
      if (p.rawCount < kFillsPageLimit) {
        return _PageResult(fills, oldest, reached, complete: true);
      }
      // A full page whose newest fill equals the cursor cannot advance.
      if (p.rawNewest == null || p.rawNewest! <= cursor) break;
      cursor = p.rawNewest!;
    }
    return _PageResult(fills, oldest, reached, complete: false);
  }

  // ---------------------------------------------------------------------------
  // Pause / resume

  /// Drops in-flight work. Coverage is kept so the next snapshot can decide
  /// whether recovery is needed; an interrupted recovery keeps its gap.
  void _pause() {
    _gen++;
    _olderGen++;
    _loadingOlder = false;
    if (_historyStatus == HistoryStatus.loading) {
      _historyStatus = HistoryStatus.notLoaded;
    }
    for (var i = 0; i < _gaps.length; i++) {
      final g = _gaps[i];
      if (g.reason.startsWith('Recovering')) {
        _gaps[i] = SyncGap(g.from, g.to, 'Recovery interrupted');
      }
    }
    _syncStatus = SyncStatus.waiting;
    _socketDown();
  }

  Future<void> _onResumed(
    WalletFeedResumed event,
    Emitter<WalletFeedState> emit,
  ) async {
    if (_viewers > 0 && _historyStatus != HistoryStatus.loaded) {
      await _loadHistory();
    }
  }

  // ---------------------------------------------------------------------------
  // Internals

  void _advanceThrough(int? rawNewest) {
    if (rawNewest == null) return;
    _coveredThrough = max(_coveredThrough ?? rawNewest, rawNewest);
  }

  void _resetData() {
    _fills = const [];
    _keys.clear();
    _incoming.clear();
    _gaps.clear();
    _coveredFrom = null;
    _coveredThrough = null;
    _historyStatus = HistoryStatus.notLoaded;
    _reachedStart = false;
    _version++;
  }

  void _enqueue(List<Fill> fills) {
    for (final f in fills) {
      if (_keys.add(f.key)) _incoming.add(f);
    }
  }

  /// Merges queued fills into a new sorted list (never mutating the list a
  /// previous state exposed).
  void _applyIncoming() {
    if (_incoming.isEmpty) return;
    final batch = List.of(_incoming)..sort();
    _incoming.clear();
    final cur = _fills;
    final merged = List<Fill>.filled(
      cur.length + batch.length,
      batch.first,
      growable: true,
    );
    var i = 0, j = 0, k = 0;
    while (i < cur.length && j < batch.length) {
      merged[k++] = cur[i].compareTo(batch[j]) <= 0 ? cur[i++] : batch[j++];
    }
    while (i < cur.length) {
      merged[k++] = cur[i++];
    }
    while (j < batch.length) {
      merged[k++] = batch[j++];
    }
    _fills = merged;
    _version++;
    _trim();
  }

  void _trim() {
    final cap = _retention;
    if (_fills.length <= cap) return;
    final kept = _fills.sublist(0, cap);
    for (var i = cap; i < _fills.length; i++) {
      _keys.remove(_fills[i].key);
    }
    _fills = kept;
    _version++;
    _coveredFrom = kept.last.time;
    _reachedStart = false;
    _gaps.removeWhere((g) => g.to < _coveredFrom!);
  }

  /// Requests an emission. Status changes flush on the next event-loop turn;
  /// live fills are [throttled] to one flush per interval.
  void _flush({bool throttled = false}) {
    if (isClosed) return;
    if (throttled) {
      _flushTimer ??= Timer(_flushInterval, () {
        _flushTimer = null;
        if (!isClosed) add(const _WalletFeedFlushed());
      });
      return;
    }
    _flushTimer?.cancel();
    _flushTimer = null;
    add(const _WalletFeedFlushed());
  }

  WalletFeedState _buildState() {
    _applyIncoming();
    return WalletFeedState(
      fills: _fills,
      version: _version,
      historyStatus: _historyStatus,
      historyError: _historyError,
      reachedStart: _reachedStart,
      loadingOlder: _loadingOlder,
      olderError: _olderError,
      syncStatus: _syncStatus,
      gaps: List.unmodifiable(_gaps),
      snapshotSeen: _snapshotSeen,
      malformedCount: _malformed,
    );
  }

  @override
  Future<void> close() {
    _gen++;
    _flushTimer?.cancel();
    _fills = const [];
    _keys.clear();
    _incoming.clear();
    return super.close();
  }
}

class _PageResult {
  _PageResult(
    this.fills,
    this.rawOldest,
    this.reachedTime, {
    required this.complete,
  });
  final List<Fill> fills;
  final int? rawOldest;
  final int? reachedTime;
  final bool complete;
}
