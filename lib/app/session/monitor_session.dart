import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';

import 'package:wallet_monitor/core/config/wallet_registry.dart';
import 'package:wallet_monitor/core/hyperliquid/hyperliquid_socket.dart';
import 'package:wallet_monitor/core/hyperliquid/models/fills_message.dart';
import 'package:wallet_monitor/core/hyperliquid/rate_limiter.dart';
import 'package:wallet_monitor/core/network/api_client.dart';
import 'package:wallet_monitor/core/storage/app_storage.dart';
import 'package:wallet_monitor/features/alerts/data/repositories/alerts_repository.dart';
import 'package:wallet_monitor/features/alerts/presentation/bloc/alerts/alerts_bloc.dart';
import 'package:wallet_monitor/features/connection/presentation/bloc/connection_bloc.dart';
import 'package:wallet_monitor/features/trades/data/repositories/trade_filters_repository.dart';
import 'package:wallet_monitor/features/trades/data/repositories/wallet_feed_repository.dart';
import 'package:wallet_monitor/features/trades/data/sources/fills_remote.dart';
import 'package:wallet_monitor/features/trades/presentation/bloc/wallet_feed/wallet_feed_bloc.dart';
import 'package:wallet_monitor/features/trades/presentation/providers/wallet_feeds.dart';

// Socket and blocs for one signed-in profile.
// close() stops the network. Late results from the old profile are ignored.
class MonitorSession {
  MonitorSession({
    required this.profileId,
    required this.registry,
    required AppStorage storage,
    ApiClient? apiClient,
    RateLimiter? rateLimiter,
    HyperliquidSocket? socket,
    this._connectivity,
  }) : apiClient = apiClient ?? ApiClient(),
       rateLimiter = rateLimiter ?? RateLimiter() {
    fillsRemote = FillsRemote(
      client: this.apiClient,
      limiter: this.rateLimiter,
    );
    this.socket =
        socket ??
        HyperliquidSocket(
          users: registry.wallets.map((w) => w.address).toList(),
        );
    connection = ConnectionBloc(this.socket);
    for (final w in registry.wallets) {
      feeds[w.address] = WalletFeedRepository(wallet: w, remote: fillsRemote);
    }
    walletFeeds = WalletFeeds({
      for (final e in feeds.entries) e.key: WalletFeedBloc(e.value),
    });
    alertsRepository = AlertsRepository(
      profileId: profileId,
      registry: registry,
      storage: storage,
    );
    alerts = AlertsBloc(alertsRepository);
    tradeFilters = TradeFiltersRepository(
      profileId: profileId,
      storage: storage,
    );
    _fillsSub = this.socket.fills.listen(_onFills);
    _stateSub = this.socket.states.listen(_onSocketState);
  }

  final String profileId;
  final WalletRegistry registry;
  final ApiClient apiClient;
  final RateLimiter rateLimiter;
  late final FillsRemote fillsRemote;
  final Connectivity? _connectivity;
  late final HyperliquidSocket socket;
  late final ConnectionBloc connection;
  late final AlertsRepository alertsRepository;
  late final AlertsBloc alerts;
  late final TradeFiltersRepository tradeFilters;
  final Map<String, WalletFeedRepository> feeds = {};
  late final WalletFeeds walletFeeds;

  StreamSubscription<FillsMessage>? _fillsSub;
  StreamSubscription<SocketState>? _stateSub;
  StreamSubscription<List<ConnectivityResult>>? _connSub;
  SocketStatus _lastStatus = SocketStatus.paused;
  // user -> connectionId that delivered its snapshot. Live fills (and alerts)
  // for any other id are dropped so feed and inbox stay aligned.
  final Map<String, int> _snapshotConn = {};
  bool _foreground = false;
  bool _closed = false;

  bool get isClosed => _closed;
  bool get isForeground => _foreground;

  void start() {
    if (_closed) return;
    _foreground = true;
    socket.start();
    _watchConnectivity();
  }

  void _watchConnectivity() {
    final c = _connectivity;
    if (c == null || _connSub != null) return;
    try {
      _connSub = c.onConnectivityChanged.listen((results) {
        if (!_closed) socket.setOffline(_isOffline(results));
      }, onError: (_) {});
      c.checkConnectivity().then((results) {
        if (!_closed) socket.setOffline(_isOffline(results));
      }, onError: (_) {});
    } catch (_) {
      // optional. the socket retries on its own if this throws.
    }
  }

  static bool _isOffline(List<ConnectivityResult> r) =>
      r.isNotEmpty && r.every((x) => x == ConnectivityResult.none);

  Future<void> pause() async {
    if (_closed || !_foreground) return;
    _foreground = false;
    _snapshotConn.clear();
    socket.stop();
    // Feeds stop before the first await: a quick resume must not be undone by
    // the rest of this pause.
    for (final f in feeds.values) {
      f.pause();
    }
    // After the feeds drop their requests, so the aborts are ignored.
    fillsRemote.cancelPending();
    final connectivity = _connSub;
    _connSub = null;
    await connectivity?.cancel();
    await alertsRepository.flush();
  }

  void resume() {
    if (_closed || _foreground) return;
    _foreground = true;
    socket.start();
    _watchConnectivity();
    for (final f in feeds.values) {
      f.resume();
    }
  }

  void _onSocketState(SocketState s) {
    if (_closed) return;
    if (_lastStatus == SocketStatus.open && s.status != SocketStatus.open) {
      _snapshotConn.clear();
      for (final f in feeds.values) {
        f.socketDown();
      }
    }
    _lastStatus = s.status;
  }

  void _onFills(FillsMessage m) {
    if (_closed || !_foreground) return;
    final feed = feeds[m.user];
    if (feed == null) return;
    if (m.isSnapshot) {
      _snapshotConn[m.user] = m.connectionId;
      feed.onSnapshot(m.fills, m.connectionId);
      alerts.add(AlertsSnapshotReceived(m.user, m.fills.inScope));
      return;
    }
    // Same gate as WalletFeedRepository.onLive: no live work until this
    // connection's snapshot has landed.
    if (_snapshotConn[m.user] != m.connectionId) return;
    feed.onLive(m.fills, m.connectionId);
    alerts.add(AlertsLiveReceived(m.user, m.fills.inScope));
  }

  // Network stops now. Blocs close after the old screens are gone.
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    _foreground = false;
    _snapshotConn.clear();
    await _fillsSub?.cancel();
    await _stateSub?.cancel();
    await _connSub?.cancel();
    socket.stop();
    for (final f in feeds.values) {
      f.pause();
    }
    fillsRemote.cancelPending();
    try {
      await alertsRepository.deactivate();
    } finally {
      Timer(const Duration(milliseconds: 500), () {
        connection.close();
        socket.dispose();
        for (final c in walletFeeds.all) {
          c.close();
        }
        for (final f in feeds.values) {
          f.dispose();
        }
        alerts.close();
        alertsRepository.dispose();
        apiClient.close();
      });
    }
  }
}
