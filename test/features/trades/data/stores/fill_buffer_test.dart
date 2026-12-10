import 'package:flutter_test/flutter_test.dart';

import 'package:wallet_monitor/core/hyperliquid/entities/fill.dart';
import 'package:wallet_monitor/core/hyperliquid/models/parsed_fills.dart';
import 'package:wallet_monitor/features/trades/data/stores/fill_buffer.dart';

import '../../../../helpers.dart';

List<Fill> fills(List<int> times) =>
    ParsedFills.parse([for (final t in times) rawFill(time: t, tid: t)])
        .inScope;

void main() {
  test('merges queued fills newest first and skips duplicates', () {
    final buffer = FillBuffer()..enqueue(fills([1, 3]));
    expect(buffer.applyIncoming(), isTrue);
    buffer.enqueue(fills([2, 3, 4]));
    buffer.applyIncoming();
    expect(buffer.fills.map((f) => f.time), [4, 3, 2, 1]);
  });

  test('nothing queued means no new list and no version bump', () {
    final buffer = FillBuffer()..enqueue(fills([1]));
    buffer.applyIncoming();
    final before = (buffer.fills, buffer.version);
    expect(buffer.applyIncoming(), isFalse);
    expect((buffer.fills, buffer.version), before);
  });

  test('trim keeps the newest and forgets dropped keys', () {
    final buffer = FillBuffer()..enqueue(fills([1, 2, 3, 4]));
    buffer.applyIncoming();
    expect(buffer.trim(2), 3);
    expect(buffer.fills.map((f) => f.time), [4, 3]);
    expect(buffer.trim(2), isNull);

    // A dropped fill can come back, e.g. from a later history page.
    buffer.enqueue(fills([1]));
    buffer.applyIncoming();
    expect(buffer.fills.map((f) => f.time), [4, 3, 1]);
  });
}
