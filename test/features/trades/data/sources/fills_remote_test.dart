import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:wallet_monitor/core/hyperliquid/errors/api_error.dart';
import 'package:wallet_monitor/core/hyperliquid/errors/api_exception.dart';
import 'package:wallet_monitor/core/hyperliquid/rate_limiter.dart';
import 'package:wallet_monitor/features/trades/data/sources/fills_remote.dart';

import '../../../../helpers.dart';

void main() {
  test(
    'a request still waiting on the limiter is not sent after cancel',
    () async {
      var sent = 0;
      final limiter = RateLimiter()..cooldown(const Duration(milliseconds: 50));
      final remote = FillsRemote(
        client: fakeApiClient((_) {
          sent++;
          return <Object?>[];
        }),
        limiter: limiter,
      );

      final pending = remote.userFills('0x1');
      remote.cancelPending();

      await expectLater(pending, throwsA(isA<ApiException>()));
      expect(sent, 0);
    },
  );

  test('a request that never answers ends at the deadline', () async {
    final remote = FillsRemote(
      client: fakeApiClient((_) => Completer<Object?>().future),
      deadline: const Duration(milliseconds: 20),
    );

    await expectLater(
      remote.userFills('0x1'),
      throwsA(
        isA<ApiException>().having((e) => e.error, 'error', ApiError.timedOut),
      ),
    );
  });

  test('asks for the latest page while one is in flight share it', () async {
    var sent = 0;
    final remote = fakeFillsRemote((_) {
      sent++;
      return <Object?>[];
    });

    await Future.wait([remote.userFills('0x1'), remote.userFills('0x1')]);
    expect(sent, 1);
    await remote.userFills('0x1');
    expect(sent, 2);
  });

  test(
    'an abandoned latest page is aborted once nobody else wants it',
    () async {
      final answer = Completer<Object?>();
      final remote = fakeFillsRemote((_) => answer.future);
      final left = Completer<void>();

      final request = remote.userFills('0x1', abandon: left.future);
      left.complete();

      await expectLater(request, throwsA(isA<ApiException>()));
    },
  );

  test(
    'a joined caller keeps the latest page alive when another leaves',
    () async {
      final answer = Completer<Object?>();
      final remote = fakeFillsRemote((_) => answer.future);
      final left = Completer<void>();

      final screen = remote.userFills('0x1', abandon: left.future);
      final recovery = remote.userFills('0x1');
      left.complete();
      await pumpEventQueue();
      answer.complete(<Object?>[]);

      final r = await recovery;
      expect(r.fills.rawCount, 0);
      // Same shared request, so the screen's copy also completes.
      expect((await screen).fills.rawCount, 0);
    },
  );
}
