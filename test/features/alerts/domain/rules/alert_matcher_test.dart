import 'package:flutter_test/flutter_test.dart';

import 'package:wallet_monitor/core/config/entities/wallet_info.dart';
import 'package:wallet_monitor/core/hyperliquid/entities/fill.dart';
import 'package:wallet_monitor/core/hyperliquid/models/fill_model.dart';
import 'package:wallet_monitor/features/alerts/domain/entities/alert_checkpoint.dart';
import 'package:wallet_monitor/features/alerts/domain/entities/alert_rule.dart';
import 'package:wallet_monitor/features/alerts/domain/rules/alert_matcher.dart';

import '../../../../helpers.dart';

const wallet = WalletInfo(
  label: 'T1',
  address: '0xf5d81a135f756ca16544e53c20fc20643ec3ad53',
);

// notional = 100 * sz
Fill fill(int time, int tid, {String sz = '200'}) =>
    FillModel.fromJson(rawFill(time: time, tid: tid, px: '100', sz: sz))!;

const rule = AlertRule(threshold: 20000, enabled: true, activatedAt: 1000);

AlertMatch run(
  List<Fill> fills, {
  AlertCheckpoint? checkpoint,
  AlertRule? withRule = rule,
  Set<String> existing = const {},
}) => matchFills(
  wallet: wallet,
  fills: fills,
  checkpoint: checkpoint ?? AlertCheckpoint(0, {}),
  rule: withRule,
  existingIds: existing,
  now: 9999,
);

void main() {
  test('fills at or above the threshold alert, newest first', () {
    final m = run([fill(2000, 1), fill(2002, 3), fill(2001, 2, sz: '10')]);
    expect(m.created.map((a) => a.fillTime), [2002, 2000]);
    expect(m.created.first.label, 'T1');
    expect(m.created.first.threshold, 20000);
    expect(m.created.first.createdAt, 9999);
    expect(m.checkpointMoved, isTrue);
  });

  test('fills before activation do not alert but still advance', () {
    final ckpt = AlertCheckpoint(0, {});
    final m = run([fill(999, 1)], checkpoint: ckpt);
    expect(m.created, isEmpty);
    expect(ckpt.time, 999);
  });

  test('no rule or a disabled rule still advances the checkpoint', () {
    final ckpt = AlertCheckpoint(0, {});
    expect(
      run([fill(2000, 1)], checkpoint: ckpt, withRule: null).created,
      isEmpty,
    );
    expect(ckpt.time, 2000);
    const off = AlertRule(threshold: 1, enabled: false, activatedAt: 0);
    expect(
      run([fill(2001, 2)], checkpoint: ckpt, withRule: off).created,
      isEmpty,
    );
    expect(ckpt.time, 2001);
  });

  test('already processed fills are skipped', () {
    final ckpt = AlertCheckpoint(0, {});
    expect(run([fill(2000, 1)], checkpoint: ckpt).created, hasLength(1));
    final again = run([fill(2000, 1)], checkpoint: ckpt);
    expect(again.created, isEmpty);
    expect(again.checkpointMoved, isFalse);
    // Same millisecond, different fill: still new.
    expect(run([fill(2000, 2)], checkpoint: ckpt).created, hasLength(1));
  });

  test('ids already in the inbox are not duplicated', () {
    final f = fill(2000, 1);
    final m = run([f], existing: {'${wallet.address}|${f.key}'});
    expect(m.created, isEmpty);
    expect(m.checkpointMoved, isTrue);
  });

  test('snapshot fills advance without alerting', () {
    final ckpt = AlertCheckpoint(0, {});
    expect(advancePastAll(ckpt, [fill(3000, 1), fill(3000, 2)]), isTrue);
    expect(ckpt.keys, hasLength(2));
    expect(advancePastAll(ckpt, [fill(3000, 1)]), isFalse);
  });
}
