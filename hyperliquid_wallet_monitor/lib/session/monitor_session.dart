import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';

import '../bloc/alerts/alerts_bloc.dart';
import '../bloc/connection/connection_bloc.dart';
import '../bloc/wallet_feed/wallet_feed_bloc.dart';
import '../config/wallets.dart';
import '../data/hyperliquid_api.dart';
import '../data/hyperliquid_socket.dart';
import '../data/storage.dart';

/// Everything that runs on behalf of one signed-in profile: the socket and
/// the blocs fed by it. Closing it stops all network activity and timers;
/// every async path checks a generation counter or `isClosed`, so late
/// results from a previous profile can never update the UI or raise alerts.
class MonitorSession {
  MonitorSession({
    required this.profileId,
    required this.registry,
    required AppStorage storage,
    HyperliquidApi? api,
    HyperliquidSocket? socket,
    this._connectivity,
  }) : api = api ?? HyperliquidApi() {
    this.socket =
        socket ??
        HyperliquidSocket(
          users: registry.wallets.map((w) => w.address).toList(),
        );
    connection = ConnectionBloc(this.socket);
    for (final w in registry.wallets) {
      feeds[w.address] = WalletFeedBloc(wallet: w, api: this.api);
    }
    alerts = AlertsBloc(
      profileId: profileId,
      storage: storage,
      registry: registry,
    );
    _fillsSub = this.socket.fills.listen(_onFills);
    _stateSub = this.socket.states.listen(_onSocketState);
  }

  final String profileId;
  final WalletRegistry registry;
  final HyperliquidApi api;
  final Connectivity? _connectivity;
  late final HyperliquidSocket socket;
  late final ConnectionBloc connection;
  late final AlertsBloc alerts;
  final Map<String, WalletFeedBloc> feeds = {};

  StreamSubscription<FillsMessage>? _fillsSub;
  StreamSubscription<SocketState>? _stateSub;
  StreamSubscription<List<ConnectivityResult>>? _connSub;
  SocketStatus _lastStatus = SocketStatus.paused;
  bool _foreground = false;
  bool _closed = false;

  bool get isClosed => _closed;

  WalletFeedBloc? feedFor(String address) => feeds[address];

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
      // Connectivity is an optimisation; the socket's own retries still work.
    }
  }

  static bool _isOffline(List<ConnectivityResult> r) =>
      r.isNotEmpty && r.every((x) => x == ConnectivityResult.none);

  /// App backgrounded: stop the socket, drop in-flight requests, persist.
  void pause() {
    if (_closed || !_foreground) return;
    _foreground = false;
    socket.stop();
    _connSub?.cancel();
    _connSub = null;
    for (final f in feeds.values) {
      f.add(const WalletFeedPaused());
    }
    alerts.add(const AlertsFlushRequested());
  }

  /// App foregrounded: reconnect (fresh snapshots drive gap recovery) and
  /// reload history for an open wallet if it was interrupted.
  void resume() {
    if (_closed || _foreground) return;
    _foreground = true;
    socket.start();
    _watchConnectivity();
    for (final f in feeds.values) {
      f.add(const WalletFeedResumed());
    }
  }

  void _onSocketState(SocketState s) {
    if (_closed) return;
    if (_lastStatus == SocketStatus.open && s.status != SocketStatus.open) {
      for (final f in feeds.values) {
        f.add(const WalletFeedSocketDown());
      }
    }
    _lastStatus = s.status;
  }

  void _onFills(FillsMessage m) {
    if (_closed || !_foreground) return;
    final feed = feeds[m.user];
    if (feed == null) return;
    if (m.isSnapshot) {
      feed.add(WalletFeedSnapshotReceived(m.fills, m.connectionId));
      alerts.add(AlertsSnapshotReceived(m.user, m.fills.inScope));
    } else {
      feed.add(WalletFeedLiveReceived(m.fills, m.connectionId));
      alerts.add(AlertsLiveReceived(m.user, m.fills.inScope));
    }
  }

  /// Stops all network work immediately. Blocs are closed shortly after,
  /// once the signed-out profile's screens have been torn down.
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    _foreground = false;
    await _fillsSub?.cancel();
    await _stateSub?.cancel();
    await _connSub?.cancel();
    socket.stop();
    for (final f in feeds.values) {
      f.add(const WalletFeedPaused());
    }
    alerts.add(const AlertsDeactivated());
    Timer(const Duration(milliseconds: 500), () {
      connection.close();
      socket.dispose();
      for (final f in feeds.values) {
        f.close();
      }
      alerts.close();
      api.close();
    });
  }
}
