import 'package:flutter_test/flutter_test.dart';

import 'package:wallet_monitor/core/hyperliquid/errors/api_error.dart';
import 'package:wallet_monitor/core/hyperliquid/errors/api_exception.dart';
import 'package:wallet_monitor/features/alerts/data/models/alerts_text_config.dart';

import '../../widget_helpers.dart';

void main() {
  test('every text config parses from its JSON file', () {
    // testTexts is lazy: touching it reads and validates every file.
    expect(testTexts.core, isNotNull);
  });

  test('templates fill their placeholders', () {
    final core = testTexts.core;
    expect(
      core.api.of(const ApiException(ApiError.httpError, statusCode: 502)),
      contains('502'),
    );
    final now = DateTime(2026);
    final ms = now.subtract(const Duration(minutes: 3)).millisecondsSinceEpoch;
    expect(core.relativeTime.since(ms, now: now), contains('3'));
  });

  test('plurals pick the singular form for one', () {
    final list = testTexts.trades.list;
    expect(list.newTrades(n: 1), isNot(contains('{n}')));
    expect(list.newTrades(n: 1), isNot(list.newTrades(n: 2)));
    expect(list.newTrades(n: 5), contains('5'));
  });

  test('a missing key fails loudly', () {
    expect(
      () => AlertsTextConfig.fromJson({'inbox': <String, Object?>{}}),
      throwsFormatException,
    );
  });
}
