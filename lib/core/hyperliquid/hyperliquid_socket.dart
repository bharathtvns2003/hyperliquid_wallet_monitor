import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import 'package:wallet_monitor/core/config/environment.dart';
import 'package:wallet_monitor/core/hyperliquid/entities/socket_error.dart';
import 'package:wallet_monitor/core/hyperliquid/entities/socket_state.dart';
import 'package:wallet_monitor/core/hyperliquid/entities/socket_status.dart';
import 'package:wallet_monitor/core/hyperliquid/models/fills_message.dart';
import 'package:wallet_monitor/core/hyperliquid/socket_frame.dart';
import 'package:wallet_monitor/core/network/payload_limit.dart';

// One socket, one userFills sub per wallet. Reconnect means a fresh snapshot.
class HyperliquidSocket {
  HyperliquidSocket({
    required List<String> users,
    WebSocketChannel Function(Uri uri)? connect,
    this.offlineProbeTimeout = const Duration(seconds: 5),
    this.connectTimeout = const Duration(seconds: 15),
  }) : _users = List.of(users),
       _open = connect ?? WebSocketChannel.connect;

  // How long an open socket has to answer after the OS reports no network.
  final Duration offlineProbeTimeout;
  // A handshake that neither succeeds nor fails would stay "connecting".
  final Duration connectTimeout;
  final List<String> _users;
  final WebSocketChannel Function(Uri uri) _open;
  final _fills = StreamController<FillsMessage>.broadcast(sync: false);
  final _states = StreamController<SocketState>.broadcast();
  SocketState _state = const SocketState(status: SocketStatus.paused);

  Stream<FillsMessage> get fills => _fills.stream;

  Stream<SocketState> get states => _states.stream;
  SocketState get state => _state;

  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _channelSub;
  Timer? _pingTimer;
  Timer? _retryTimer;
  Timer? _stableTimer;
  Timer? _probeTimer;
  Timer? _connectTimer;
  Future<void> _frames = Future<void>.value();
  int _attempt = 0;
  int _connectionId = 0;
  bool _wanted = false;
  bool _offline = false;
  bool _disposed = false;
  DateTime? _lastFrame;
  void Function()? _onNextFrame;
  DateTime? _lastPingSent;
  final _random = Random();

  int get connectionId => _connectionId;

  void start() {
    if (_disposed) return;
    _wanted = true;
    if (_channel == null && _retryTimer == null) _connect();
  }

  void stop() {
    _wanted = false;
    _teardown();
    _retryTimer?.cancel();
    _retryTimer = null;
    _setState(SocketStatus.paused);
  }

  // Hint only. Some simulators lie, so offline just slows retries to 30s.
  void setOffline(bool offline) {
    if (_offline == offline) return;
    _offline = offline;
    if (!_wanted || _disposed) return;
    if (offline) {
      if (_state.status == SocketStatus.open) {
        _probe();
      } else {
        // Drop a half-open attempt so the retry doesn't leave it behind.
        _teardown();
        _retryTimer?.cancel();
        _retryTimer = Timer(const Duration(seconds: 30), _connect);
        _setState(SocketStatus.offline, lastError: SocketError.noNetwork);
      }
      return;
    }
    _probeTimer?.cancel();
    if (_state.status != SocketStatus.open &&
        _state.status != SocketStatus.connecting) {
      // Network is back: retry promptly instead of waiting out the backoff.
      _retryTimer?.cancel();
      _retryTimer = null;
      _attempt = 0;
      _connect();
    }
  }

  // The hint can be wrong, so ask the server before dropping the connection.
  void _probe() {
    final sentAt = DateTime.now();
    var answered = false;
    _onNextFrame = () => answered = true;
    _lastPingSent = sentAt;
    _send({'method': 'ping'});
    _probeTimer?.cancel();
    _probeTimer = Timer(offlineProbeTimeout, () {
      if (!answered) _scheduleRetry(SocketError.noNetwork);
    });
  }

  void _connect() {
    if (_disposed || !_wanted) return;
    _retryTimer = null;
    _connectionId++;
    final myId = _connectionId;
    _setState(SocketStatus.connecting);
    final WebSocketChannel channel;
    try {
      channel = _open(Uri.parse(kWsEndpoint));
    } catch (e) {
      _scheduleRetry(SocketError.couldNotOpen);
      return;
    }
    _channel = channel;
    _connectTimer = Timer(connectTimeout, () {
      if (myId == _connectionId) _scheduleRetry(SocketError.connectionFailed);
    });
    channel.ready.then(
      (_) {
        if (myId != _connectionId || _disposed) return;
        _connectTimer?.cancel();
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
        _scheduleRetry(SocketError.connectionFailed);
      },
    );
    _channelSub = channel.stream.listen(
      (data) {
        if (myId != _connectionId) return;
        _onFrame(data);
      },
      onError: (Object e) {
        if (myId != _connectionId) return;
        _scheduleRetry(SocketError.connectionError);
      },
      onDone: () {
        if (myId != _connectionId) return;
        _scheduleRetry(SocketError.closedByServer);
      },
      cancelOnError: true,
    );
  }

  void _onFrame(Object? data) {
    _lastFrame = DateTime.now();
    _onNextFrame?.call();
    _onNextFrame = null;
    if (data is! String || data.length > kMaxPayloadBytes) return;
    final connectionId = _connectionId;
    // In order, so a large snapshot cannot land after a later live fill.
    _frames = _frames
        .then((_) => _takeFrame(data, connectionId))
        .catchError((Object _) {});
  }

  Future<void> _takeFrame(String data, int connectionId) async {
    if (_disposed || connectionId != _connectionId) return;
    final SocketFrame? frame;
    try {
      frame = data.length >= kSocketIsolateBytes
          ? await compute(SocketFrame.decode, data)
          : SocketFrame.decode(data);
    } catch (_) {
      return;
    }
    if (frame == null || _disposed || connectionId != _connectionId) return;
    switch (frame.channel) {
      case 'userFills':
        final user = frame.user;
        final fills = frame.fills;
        if (user == null || fills == null || !_users.contains(user)) return;
        _fills.add(
          FillsMessage(
            user: user,
            isSnapshot: frame.isSnapshot,
            fills: fills,
            connectionId: connectionId,
          ),
        );
      case 'error':
        _setState(
          _state.status,
          lastError: SocketError.serverError,
          serverMessage: frame.serverMessage,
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
        _scheduleRetry(SocketError.heartbeatTimedOut);
        return;
      }
      if (ping == null || now.difference(ping) >= const Duration(seconds: 20)) {
        _lastPingSent = now;
        _send({'method': 'ping'});
      }
      // Publish lastMessageAt at heartbeat cadence rather than per frame.
      _setState(
        _state.status,
        lastError: _state.lastError,
        serverMessage: _state.serverMessage,
      );
    });
  }

  void _send(Map<String, Object?> msg) {
    try {
      _channel?.sink.add(jsonEncode(msg));
    } catch (_) {}
  }

  void _scheduleRetry(SocketError reason) {
    _teardown();
    if (!_wanted || _disposed) return;
    _retryTimer?.cancel();
    if (_offline) {
      _retryTimer = Timer(const Duration(seconds: 30), _connect);
      _setState(SocketStatus.offline, lastError: SocketError.noNetwork);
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
    _probeTimer?.cancel();
    _probeTimer = null;
    _connectTimer?.cancel();
    _connectTimer = null;
    _onNextFrame = null;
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
    SocketError? lastError,
    String? serverMessage,
    DateTime? connectedSince,
  }) {
    if (_disposed) return;
    final prev = _state;
    _state = SocketState(
      status: status,
      lastMessageAt: _lastFrame,
      nextRetryAt: status == SocketStatus.waitingToRetry ? nextRetryAt : null,
      lastError: lastError,
      serverMessage: serverMessage,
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
