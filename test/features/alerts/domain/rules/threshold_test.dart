import 'package:flutter_test/flutter_test.dart';

import 'package:wallet_monitor/features/alerts/domain/rules/threshold_rules.dart';

void main() {
  test('threshold validation', () {
    expect(validateThreshold(0), isNotNull);
    expect(validateThreshold(-5), isNotNull);
    expect(validateThreshold(double.nan), isNotNull);
    expect(validateThreshold(double.infinity), isNotNull);
    expect(validateThreshold(10), isNull);
    expect(validateThreshold(2e12), isNotNull);
  });

  test('threshold input parsing', () {
    expect(parseThresholdInput(r'$10,000.5'), 10000.5);
    expect(parseThresholdInput(' 250 '), 250);
    expect(parseThresholdInput('1,234,567'), 1234567);
    expect(parseThresholdInput('10,5'), isNull);
    expect(parseThresholdInput('1,00'), isNull);
    expect(parseThresholdInput(r'1$000'), isNull);
    expect(parseThresholdInput('1e5'), isNull);
    expect(parseThresholdInput('abc'), isNull);
    expect(parseThresholdInput(''), isNull);
  });

  test('meetsThreshold is exact at the boundary', () {
    // As doubles 1000.02 * 7 == 7000.139999999999.
    expect(meetsThreshold(px: '1000.02', sz: '7', threshold: 7000.14), isTrue);
    expect(meetsThreshold(px: '0.3', sz: '3', threshold: 0.9), isTrue);
    expect(meetsThreshold(px: '100', sz: '100', threshold: 10000), isTrue);
    // One cent under does not.
    expect(meetsThreshold(px: '1000.02', sz: '7', threshold: 7000.15), isFalse);
    expect(meetsThreshold(px: '99.99', sz: '100', threshold: 10000), isFalse);
    // Tiny and exponent-form values.
    expect(meetsThreshold(px: '0.0001', sz: '1', threshold: 1e-4), isTrue);
    expect(meetsThreshold(px: '0.0001', sz: '1', threshold: 1.1e-4), isFalse);
  });
}
