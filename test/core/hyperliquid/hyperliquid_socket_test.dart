import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import 'package:wallet_monitor/core/hyperliquid/entities/socket_error.dart';
import 'package:wallet_monitor/core/hyperliquid/entities/socket_status.dart';
import 'package:wallet_monitor/core/hyperliquid/hyperliquid_socket.dart';
import 'package:wallet_monitor/core/hyperliquid/models/fills_message.dart';
import 'package:wallet_monitor/core/hyperliquid/socket_frame.dart';

import '../../helpers.dart';

const user = '0xf5d81a135f756ca16544e53c20fc20643ec3ad53';

class FakeSink implements WebSocketSink {
  final sent = <Map<String, Object?>>[];
  bool closed = false;

  @override
  void add(Object? data) =>
      sent.add(jsonDecode(data as String) as Map<String, Object?>);

  @override
  Future<void> close([int? closeCode, String? closeReason]) async =>
      closed = true;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeChannel implements WebSocketChannel {
  final server = StreamController<Object?>();
  final ready_ = Completer<void>();
  @override
  final FakeSink sink = FakeSink();

  @override
  Stream<Object?> get stream => server.stream;

  @override
  Future<void> get ready => ready_.future;

  void push(Map<String, Object?> frame) => server.add(jsonEncode(frame));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> flush() => Future<void>.delayed(const Duration(milliseconds: 10));

void main() {
  late List<FakeChannel> channels;
  late HyperliquidSocket socket;

  setUp(() {
    channels = [];
    socket = HyperliquidSocket(
      users: [user],
      offlineProbeTimeout: const Duration(milliseconds: 50),
      connect: (_) {
        final c = FakeChannel();
        channels.add(c);
        return c;
      },
    );
  });

  tearDown(() => socket.dispose());

  Future<FakeChannel> open() async {
    socket.start();
    final c = channels.last;
    c.ready_.complete();
    await flush();
    return c;
  }

  test('subscribes to every wallet once the channel is ready', () async {
    final c = await open();
    expect(socket.state.status, SocketStatus.open);
    expect(c.sink.sent, [
      {
        'method': 'subscribe',
        'subscription': {
          'type': 'userFills',
          'user': user,
          'aggregateByTime': false,
        },
      },
    ]);
  });

  test('forwards a snapshot for a known wallet', () async {
    final c = await open();
    final got = <FillsMessage>[];
    socket.fills.listen(got.add);
    c.push({
      'channel': 'userFills',
      'data': {
        'user': user.toUpperCase(),
        'isSnapshot': true,
        'fills': [rawFill(time: 1, tid: 1)],
      },
    });
    await flush();
    expect(got, hasLength(1));
    expect(got.single.user, user);
    expect(got.single.isSnapshot, isTrue);
    expect(got.single.fills.inScope, hasLength(1));
  });

  test('ignores fills for wallets it did not subscribe to', () async {
    final c = await open();
    final got = <FillsMessage>[];
    socket.fills.listen(got.add);
    c.push({
      'channel': 'userFills',
      'data': {
        'user': '0x0000000000000000000000000000000000000001',
        'fills': [rawFill(time: 1, tid: 1)],
      },
    });
    await flush();
    expect(got, isEmpty);
  });

  test('server closing the stream schedules a retry', () async {
    final c = await open();
    await c.server.close();
    await flush();
    expect(socket.state.status, SocketStatus.waitingToRetry);
    expect(socket.state.lastError, SocketError.closedByServer);
    expect(socket.state.nextRetryAt, isNotNull);
    expect(c.sink.closed, isTrue);
  });

  test('error frames surface the server message', () async {
    final c = await open();
    c.push({'channel': 'error', 'data': 'Invalid subscription'});
    await flush();
    expect(socket.state.status, SocketStatus.open);
    expect(socket.state.lastError, SocketError.serverError);
    expect(socket.state.serverMessage, 'Invalid subscription');
  });

  test('error frames strip bidi and control characters', () async {
    final c = await open();
    c.push({'channel': 'error', 'data': 'bad\u202Etext'});
    await flush();
    expect(socket.state.serverMessage, 'badtext');
  });

  test('a large userFills frame is decoded off the caller', () async {
    final c = await open();
    final got = <FillsMessage>[];
    socket.fills.listen(got.add);
    final fills = <Map<String, Object?>>[];
    var payload = '';
    while (payload.length < kSocketIsolateBytes) {
      fills.add(rawFill(time: fills.length + 1, tid: fills.length + 1));
      payload = jsonEncode({
        'channel': 'userFills',
        'data': {'user': user, 'isSnapshot': true, 'fills': fills},
      });
    }
    c.server.add(payload);
    final deadline = DateTime.now().add(const Duration(seconds: 5));
    while (got.isEmpty && DateTime.now().isBefore(deadline)) {
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
    expect(got, hasLength(1));
    expect(got.single.fills.inScope.length, fills.length);
    expect(got.single.isSnapshot, isTrue);
  });

  test('going offline while not connected shows offline', () async {
    socket.start();
    socket.setOffline(true);
    expect(socket.state.status, SocketStatus.offline);
    expect(socket.state.lastError, SocketError.noNetwork);
  });

  test('offline hint drops an open socket that stops answering', () async {
    final c = await open();
    socket.setOffline(true);
    expect(c.sink.sent.last, {'method': 'ping'});
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(socket.state.status, SocketStatus.offline);
    expect(c.sink.closed, isTrue);
  });

  test('offline hint keeps a socket that still answers', () async {
    final c = await open();
    socket.setOffline(true);
    c.push({'channel': 'pong'});
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(socket.state.status, SocketStatus.open);
    expect(c.sink.closed, isFalse);
  });

  test('a handshake that never answers is retried', () async {
    final stuck = FakeChannel();
    final slow = HyperliquidSocket(
      users: [user],
      connect: (_) => stuck,
      connectTimeout: const Duration(milliseconds: 20),
    )..start();
    addTearDown(slow.dispose);
    expect(slow.state.status, SocketStatus.connecting);

    await Future<void>.delayed(const Duration(milliseconds: 60));

    expect(slow.state.status, SocketStatus.waitingToRetry);
    expect(slow.state.lastError, SocketError.connectionFailed);
    expect(stuck.sink.closed, isTrue);
  });
}
