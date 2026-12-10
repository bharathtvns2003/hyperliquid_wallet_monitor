import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import 'package:wallet_monitor/app/session/monitor_session.dart';
import 'package:wallet_monitor/core/config/wallet_registry.dart';
import 'package:wallet_monitor/core/hyperliquid/hyperliquid_socket.dart';
import 'package:wallet_monitor/core/storage/app_storage.dart';
import 'package:wallet_monitor/features/auth/config/demo_profiles.dart';

import '../../helpers.dart';

const addr = '0xf5d81a135f756ca16544e53c20fc20643ec3ad53';

class _Sink implements WebSocketSink {
  @override
  void add(Object? data) {}

  @override
  Future<void> close([int? closeCode, String? closeReason]) async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Channel implements WebSocketChannel {
  final server = StreamController<Object?>();
  final ready_ = Completer<void>();
  @override
  final _Sink sink = _Sink();

  @override
  Stream<Object?> get stream => server.stream;

  @override
  Future<void> get ready => ready_.future;

  void push(Map<String, Object?> frame) => server.add(jsonEncode(frame));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> flush() => Future<void>.delayed(const Duration(milliseconds: 20));
Future<void> settleLive() =>
    Future<void>.delayed(const Duration(milliseconds: 250));

void main() {
  final registry = WalletRegistry.fromConfig([(label: 'T1', address: addr)]);

  test('live fills before the snapshot do not alert', () async {
    SharedPreferences.setMockInitialValues({});
    final storage = await AppStorage.open();
    await storage.writeJson(AppStorage.ruleKey(kDemoProfiles.first.id, addr), {
      'threshold': 1.0,
      'enabled': true,
      'activatedAt': 0,
    });

    final channels = <_Channel>[];
    final session = MonitorSession(
      profileId: kDemoProfiles.first.id,
      registry: registry,
      storage: storage,
      apiClient: fakeApiClient((_) => <Object?>[]),
      socket: HyperliquidSocket(
        users: [addr],
        connect: (_) {
          final c = _Channel();
          channels.add(c);
          return c;
        },
      ),
    );

    session.start();
    final c = channels.single;
    c.ready_.complete();
    await flush();

    c.push({
      'channel': 'userFills',
      'data': {
        'user': addr,
        'isSnapshot': false,
        'fills': [rawFill(time: 10, tid: 10, px: '100.0', sz: '2.0')],
      },
    });
    await flush();
    expect(session.alerts.state.inbox, isEmpty);
    expect(session.feeds[addr]!.current.fills, isEmpty);

    c.push({
      'channel': 'userFills',
      'data': {
        'user': addr,
        'isSnapshot': true,
        'fills': [rawFill(time: 5, tid: 5)],
      },
    });
    await flush();
    expect(session.feeds[addr]!.current.fills, hasLength(1));

    c.push({
      'channel': 'userFills',
      'data': {
        'user': addr,
        'isSnapshot': false,
        'fills': [rawFill(time: 20, tid: 20, px: '100.0', sz: '2.0')],
      },
    });
    await settleLive();
    expect(session.alerts.state.inbox, hasLength(1));
    expect(session.feeds[addr]!.current.fills.length, greaterThanOrEqualTo(2));

    await session.close();
    await Future<void>.delayed(const Duration(milliseconds: 600));
  });
}
