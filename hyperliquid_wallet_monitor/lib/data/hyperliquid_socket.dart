import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:equatable/equatable.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import '../config/wallet_config.dart';
import 'fill.dart';

enum SocketStatus {
  /// Not started, or stopped because the app is backgrounded / signed out.
  paused,
  connecting,
  open,

  /// Waiting for the backoff timer before the next attempt.
  waitingToRetry,

  /// Device reports no network; we wait for connectivity to return.
  offline,
}

class SocketState extends Equatable {
  const SocketState({
    required this.status,
    this.lastMessageAt,
    this.nextRetryAt,
    this.lastError,
    this.connectedSince,
  });

  final SocketStatus status;

  /// Device time of the last frame received (any channel, including pong).
  /// This is connection health, independent of whether trades happen.
  final DateTime? lastMessageAt;
  final DateTime? nextRetryAt;
  final String? lastError;
  final DateTime? connectedSince;

  @override
  List<Object?> get props => [
    status,
    lastMessageAt,
    nextRetryAt,
    lastError,
    connectedSince,
  ];
}

/// One userFills message for one wallet.
class FillsMessage {
  FillsMessage({
    required this.user,
    required this.isSnapshot,
    required this.fills,
    required this.connectionId,
  });
  final String user;
  final bool isSnapshot;
  final ParsedFills fills;

  /// Increments on every new connection so consumers can tell which
  /// subscription a snapshot belongs to.
  final int connectionId;
}

/// Single shared WebSocket carrying one `userFills` subscription per wallet.
///
/// Handles heartbeat, exponential backoff with jitter, and resubscription.
/// Each reconnect produces a fresh snapshot per wallet.
class HyperliquidSocket {
  HyperliquidSocket({required List<String> users}) : _users = List.of(users);

  final List<String> _users;
  final _fills = StreamController<FillsMessage>.broadcast(sync: false);
  final _states = StreamController<SocketState>.broadcast();
  SocketState _state = const SocketState(status: SocketStatus.paused);

  Stream<FillsMessage> get fills => _fills.stream;

  /// Connection health; emits on status changes and at heartbeat cadence.
  Stream<SocketState> get states => _states.stream;
  SocketState get state => _state;

  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _channelSub;
  Timer? _pingTimer;
  Timer? _retryTimer;
  Timer? _stableTimer;
  int _attempt = 0;
  int _connectionId = 0;
  bool _wanted = false;
  bool _offline = false;
  bool _disposed = false;
  DateTime? _lastFrame;
  DateTime? _lastPingSent;
  final _random = Random();

  int get connectionId => _connectionId;

  void start() {
    if (_disposed) return;
    _wanted = true;
    if (_channel == null && _retryTimer == null) _connect();
  }

  /// Closes the connection and cancels all timers. Safe to call repeatedly.
  void stop() {
    _wanted = false;
    _teardown();
    _retryTimer?.cancel();
    _retryTimer = null;
    _setState(SocketStatus.paused);
  }

  /// Connectivity hint from the platform. Platform reports can be wrong
  /// (e.g. some simulators), so "offline" only slows retries to a 30s probe
  /// instead of blocking connection attempts entirely.
  void setOffline(bool offline) {
    if (_offline == offline) return;
    _offline = offline;
    if (!_wanted || _disposed) return;
    if (offline) {
      if (_state.status != SocketStatus.open) {
        _retryTimer?.cancel();
        _retryTimer = Timer(const Duration(seconds: 30), _connect);
        _setState(SocketStatus.offline, lastError: 'No network connection');
      }
    } else if (_state.status != SocketStatus.open &&
        _state.status != SocketStatus.connecting) {
      // Network is back: retry promptly instead of waiting out the backoff.
      _retryTimer?.cancel();
      _retryTimer = null;
      _attempt = 0;
      _connect();
    }
  }

  void _connect() {
    if (_disposed || !_wanted) return;
    _retryTimer = null;
    _connectionId++;
    final myId = _connectionId;
    _setState(SocketStatus.connecting);
    final WebSocketChannel channel;
    try {
      channel = WebSocketChannel.connect(Uri.parse(kWsEndpoint));
    } catch (e) {
      _scheduleRetry('Could not open connection');
      return;
    }
    _channel = channel;
    channel.ready.then(
      (_) {
        if (myId != _connectionId || _disposed) return;
        _lastFrame = DateTime.now();
        _setState(SocketStatus.open, connectedSince: DateTime.now());
        for (final user in _users) {
          _send({
            'method': 'subscribe',
            'subscription': {
              'type': 'userFills',
              'user': user,
              'aggregateByTime': false,
            },
          });
        }
        _startHeartbeat();
        // Only reset backoff once the connection has proven stable, so a server
        // that accepts then immediately drops us cannot cause a tight loop.
        _stableTimer?.cancel();
        _stableTimer = Timer(const Duration(seconds: 30), () => _attempt = 0);
      },
      onError: (Object e) {
        if (myId != _connectionId) return;
        _scheduleRetry('Connection failed');
      },
    );
    _channelSub = channel.stream.listen(
      (data) {
        if (myId != _connectionId) return;
        _onFrame(data);
      },
      onError: (Object e) {
        if (myId != _connectionId) return;
        _scheduleRetry('Connection error');
      },
      onDone: () {
        if (myId != _connectionId) return;
        _scheduleRetry('Connection closed by server');
      },
      cancelOnError: true,
    );
  }

  void _onFrame(Object? data) {
    _lastFrame = DateTime.now();
    if (data is! String || data.length > 8 * 1024 * 1024) return;
    Object? msg;
    try {
      msg = jsonDecode(data);
    } catch (_) {
      return;
    }
    if (msg is! Map) return;
    final channel = msg['channel'];
    final payload = msg['data'];
    switch (channel) {
      case 'userFills':
        if (payload is! Map) return;
        final user = payload['user'];
        if (user is! String) return;
        final normalized = user.toLowerCase();
        if (!_users.contains(normalized)) return;
        final ParsedFills parsed;
        try {
          parsed = ParsedFills.parse(payload['fills']);
        } on FormatException {
          return;
        }
        _fills.add(
          FillsMessage(
            user: normalized,
            isSnapshot: payload['isSnapshot'] == true,
            fills: parsed,
            connectionId: _connectionId,
          ),
        );
      case 'error':
        _setState(
          _state.status,
          lastError: payload is String
              ? payload.substring(0, min(payload.length, 200))
              : 'Server error',
        );
      default:
        break; // pong and other channels only refresh _lastFrame.
    }
  }

  void _startHeartbeat() {
    _pingTimer?.cancel();
    // The server drops connections that send nothing for 60s; ping every 20s
    // and treat 15s of silence after a ping as a dead connection.
    _pingTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      final now = DateTime.now();
      final last = _lastFrame ?? now;
      final ping = _lastPingSent;
      if (ping != null &&
          ping.isAfter(last) &&
          now.difference(ping) > const Duration(seconds: 15)) {
        _scheduleRetry('Heartbeat timed out');
        return;
      }
      if (ping == null || now.difference(ping) >= const Duration(seconds: 20)) {
        _lastPingSent = now;
        _send({'method': 'ping'});
      }
      // Publish lastMessageAt at heartbeat cadence rather than per frame.
      _setState(_state.status, lastError: _state.lastError);
    });
  }

  void _send(Map<String, Object?> msg) {
    try {
      _channel?.sink.add(jsonEncode(msg));
    } catch (_) {}
  }

  void _scheduleRetry(String reason) {
    _teardown();
    if (!_wanted || _disposed) return;
    _retryTimer?.cancel();
    if (_offline) {
      _retryTimer = Timer(const Duration(seconds: 30), _connect);
      _setState(SocketStatus.offline, lastError: 'No network connection');
      return;
    }
    // 1s, 2s, 4s ... capped at 30s, with +/-25% jitter. Also keeps us well
    // under the 30-new-connections-per-minute limit.
    final base = min(30000, 1000 * pow(2, _attempt).toInt());
    final jitter = (base * 0.25 * (_random.nextDouble() * 2 - 1)).round();
    final delay = Duration(milliseconds: max(500, base + jitter));
    _attempt = min(_attempt + 1, 10);
    final at = DateTime.now().add(delay);
    _setState(SocketStatus.waitingToRetry, nextRetryAt: at, lastError: reason);
    _retryTimer = Timer(delay, _connect);
  }

  void _teardown() {
    _pingTimer?.cancel();
    _pingTimer = null;
    _stableTimer?.cancel();
    _stableTimer = null;
    _lastPingSent = null;
    _channelSub?.cancel();
    _channelSub = null;
    final ch = _channel;
    _channel = null;
    if (ch != null) {
      // Bump the id so any frames/callbacks still in flight are ignored.
      _connectionId++;
      try {
        ch.sink.close();
      } catch (_) {}
    }
  }

  void _setState(
    SocketStatus status, {
    DateTime? nextRetryAt,
    String? lastError,
    DateTime? connectedSince,
  }) {
    if (_disposed) return;
    final prev = _state;
    _state = SocketState(
      status: status,
      lastMessageAt: _lastFrame,
      nextRetryAt: status == SocketStatus.waitingToRetry ? nextRetryAt : null,
      lastError: lastError,
      connectedSince: status == SocketStatus.open
          ? (connectedSince ?? prev.connectedSince)
          : null,
    );
    _states.add(_state);
  }

  void dispose() {
    stop();
    _disposed = true;
    _fills.close();
    _states.close();
  }
}
