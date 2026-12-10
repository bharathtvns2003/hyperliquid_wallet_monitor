import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wallet_monitor/bloc/alerts/alerts_bloc.dart';
import 'package:wallet_monitor/config/wallets.dart';
import 'package:wallet_monitor/data/fill.dart';
import 'package:wallet_monitor/data/storage.dart';

import 'helpers.dart';

const addr = '0xf5d81a135f756ca16544e53c20fc20643ec3ad53';

Fill fill(int time, int tid, {String px = '100', String sz = '200'}) =>
    Fill.tryParse(rawFill(time: time, tid: tid, px: px, sz: sz))!;

Future<void> pump() => Future<void>.delayed(Duration.zero);

void main() {
  late AppStorage storage;
  final registry = WalletRegistry.fromConfig([
    (label: 'Trader 1', address: addr),
  ]);
  var now = 1000;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    storage = await AppStorage.open();
    now = 1000;
  });

  AlertsBloc build([String profile = 'alice']) => AlertsBloc(
    profileId: profile,
    storage: storage,
    registry: registry,
    nowMs: () => now,
  );

  Future<void> saveRule(AlertsBloc b, double threshold, bool enabled) async {
    b.add(
      AlertRuleSaved(address: addr, threshold: threshold, enabled: enabled),
    );
    await pump();
  }

  Future<void> live(AlertsBloc b, List<Fill> fills) async {
    b.add(AlertsLiveReceived(addr, fills));
    await pump();
  }

  test('threshold validation', () {
    expect(validateThreshold(0), isNotNull);
    expect(validateThreshold(-5), isNotNull);
    expect(validateThreshold(double.nan), isNotNull);
    expect(validateThreshold(double.infinity), isNotNull);
    expect(validateThreshold(10), isNull);
    expect(parseThresholdInput(r'$10,000.5'), 10000.5);
    expect(parseThresholdInput('1e5'), isNull);
    expect(parseThresholdInput('abc'), isNull);
  });

  blocTest<AlertsBloc, AlertsState>(
    'live fill at or above threshold alerts once',
    build: build,
    act: (b) async {
      await saveRule(b, 20000, true);
      // Notional 100*200 = 20000 meets the threshold exactly.
      b.add(AlertsLiveReceived(addr, [fill(2000, 1)]));
      // Redelivery after reconnect is rejected by the checkpoint.
      b.add(AlertsLiveReceived(addr, [fill(2000, 1)]));
    },
    verify: (b) {
      expect(b.state.inbox.length, 1);
      expect(b.state.unreadCount, 1);
      expect(b.state.batchSeq, 1);
    },
  );

  test(
    'below threshold, disabled rule and pre-activation fills do not alert',
    () async {
      final b = build();
      await saveRule(b, 50000, true);
      await live(b, [fill(2000, 1)]);
      expect(b.state.inbox, isEmpty);
      await saveRule(b, 1, false);
      await live(b, [fill(2001, 2)]);
      expect(b.state.inbox, isEmpty);
      now = 5000;
      await saveRule(b, 1, true);
      await live(b, [fill(4000, 3)]);
      expect(b.state.inbox, isEmpty, reason: 'before activation');
      await live(b, [fill(5001, 4)]);
      expect(b.state.inbox.length, 1);
      await b.close();
    },
  );

  test('invalid thresholds and unknown wallets are rejected', () async {
    final b = build();
    b.add(const AlertRuleSaved(address: addr, threshold: 0, enabled: true));
    b.add(
      const AlertRuleSaved(
        address: '0x0000000000000000000000000000000000000001',
        threshold: 5,
        enabled: true,
      ),
    );
    await pump();
    expect(b.state.rules, isEmpty);
    await b.close();
  });

  test('snapshot fills never alert but advance the checkpoint', () async {
    final b = build();
    await saveRule(b, 1, true);
    b.add(AlertsSnapshotReceived(addr, [fill(3000, 1), fill(3000, 2)]));
    await pump();
    expect(b.state.unreadCount, 0);
    // Same fills delivered again as "live" are already processed.
    await live(b, [fill(3000, 1), fill(3000, 2)]);
    expect(b.state.inbox, isEmpty);
    // A different fill in the same millisecond is still new.
    await live(b, [fill(3000, 3)]);
    expect(b.state.inbox.length, 1);
    await b.close();
  });

  test(
    'checkpoint and inbox persist across relaunch; profiles are isolated',
    () async {
      final a = build('alice');
      await saveRule(a, 1, true);
      await live(a, [fill(2000, 1)]);
      a.add(const AlertsFlushRequested());
      await pump();

      final relaunched = build('alice');
      expect(relaunched.state.inbox.length, 1);
      expect(relaunched.state.ruleFor(addr)!.threshold, 1);
      await live(relaunched, [fill(2000, 1)]);
      expect(relaunched.state.inbox.length, 1);

      final bob = build('bob');
      expect(bob.state.inbox, isEmpty);
      expect(bob.state.ruleFor(addr), isNull);
      expect(bob.checkpointFor(addr), isNull);
      await Future.wait([a.close(), relaunched.close(), bob.close()]);
    },
  );

  test('read status persists and inbox is bounded', () async {
    final b = build();
    await saveRule(b, 1, true);
    for (var i = 0; i < kInboxLimit + 20; i++) {
      b.add(AlertsLiveReceived(addr, [fill(2000 + i, i + 1)]));
    }
    await pump();
    expect(b.state.inbox.length, kInboxLimit);
    expect(b.state.inbox.first.fillTime, 2000 + kInboxLimit + 19);

    b.add(AlertMarkedRead(b.state.inbox.first.id));
    await pump();
    expect(b.state.unreadCount, kInboxLimit - 1);
    await b.close();
    expect(build().state.unreadCount, kInboxLimit - 1);
  });

  test('deactivated bloc ignores late fills', () async {
    final b = build();
    await saveRule(b, 1, true);
    b.add(const AlertsDeactivated());
    await live(b, [fill(2000, 1)]);
    expect(b.state.inbox, isEmpty);
    await b.close();
  });
}
