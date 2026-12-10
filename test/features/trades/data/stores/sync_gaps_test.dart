import 'package:flutter_test/flutter_test.dart';

import 'package:wallet_monitor/features/trades/data/stores/sync_gaps.dart';
import 'package:wallet_monitor/features/trades/domain/entities/gap_reason.dart';
import 'package:wallet_monitor/features/trades/domain/entities/sync_gap.dart';

void main() {
  test('pausing turns recovering gaps into interrupted ones', () {
    final gaps = SyncGaps()
      ..add(const SyncGap(1, 2, GapReason.recovering))
      ..add(const SyncGap(3, 4, GapReason.tooManyToRecover));
    expect(gaps.hasInterrupted, isFalse);
    gaps.markInterrupted();
    expect(gaps.snapshot().map((g) => g.reason), [
      GapReason.interrupted,
      GapReason.tooManyToRecover,
    ]);
    expect(gaps.hasInterrupted, isTrue);
  });

  test('replace swaps in place, or adds if the old gap is gone', () {
    const a = SyncGap(1, 2, GapReason.recovering);
    const b = SyncGap(1, 2, GapReason.couldNotRecover);
    final gaps = SyncGaps()..add(a);
    gaps.replace(a, b);
    expect(gaps.snapshot(), [b]);
    gaps.replace(a, a);
    expect(gaps.snapshot(), [b, a]);
  });

  test('dropBefore removes gaps older than what we keep', () {
    final gaps = SyncGaps()
      ..add(const SyncGap(1, 5, GapReason.recovering))
      ..add(const SyncGap(6, 10, GapReason.recovering));
    gaps.dropBefore(6);
    expect(gaps.snapshot().single.from, 6);
  });
}
