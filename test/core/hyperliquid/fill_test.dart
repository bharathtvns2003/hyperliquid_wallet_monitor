import 'package:flutter_test/flutter_test.dart';

import 'package:wallet_monitor/core/hyperliquid/entities/fill_side.dart';
import 'package:wallet_monitor/core/hyperliquid/models/fill_model.dart';
import 'package:wallet_monitor/core/hyperliquid/models/parsed_fills.dart';

import '../../helpers.dart';

void main() {
  test('parses a valid fill and computes notional', () {
    final f = FillModel.fromJson(
      rawFill(time: 1, tid: 5, px: '60.5', sz: '2'),
    )!;
    expect(f.notional, closeTo(121, 1e-9));
    expect(f.side, FillSide.buy);
    expect(f.key, '5:1');
  });

  test('rejects malformed fills without throwing', () {
    expect(FillModel.fromJson(null), isNull);
    expect(FillModel.fromJson({'coin': 'BTC'}), isNull);
    expect(
      FillModel.fromJson({...rawFill(time: 1, tid: 1), 'px': 'abc'}),
      isNull,
    );
    expect(
      FillModel.fromJson({...rawFill(time: 1, tid: 1), 'side': 'X'}),
      isNull,
    );
    expect(
      FillModel.fromJson({...rawFill(time: 1, tid: 1), 'sz': '-1'}),
      isNull,
    );
    expect(
      FillModel.fromJson({...rawFill(time: 1, tid: 1), 'time': '1'}),
      isNull,
    );
  });

  test('scope keeps core perps only', () {
    expect(isCorePerpCoin('BTC'), isTrue);
    expect(isCorePerpCoin('kPEPE'), isTrue);
    expect(isCorePerpCoin('@107'), isFalse);
    expect(isCorePerpCoin('PURR/USDC'), isFalse);
    expect(isCorePerpCoin('xyz:TSLA'), isFalse);
  });

  test('ParsedFills tracks raw bounds over out-of-scope fills too', () {
    final p = ParsedFills.parse([
      rawFill(time: 10, tid: 1),
      rawFill(time: 30, tid: 2, coin: '@107'),
      rawFill(time: 5, tid: 3, coin: 'xyz:SP500'),
      {'garbage': true},
    ]);
    expect(p.inScope.length, 1);
    expect(p.rawCount, 4);
    expect(p.rawOldest, 5);
    expect(p.rawNewest, 30);
    expect(p.malformed, 1);
  });

  test('ParsedFills throws on non-list payloads', () {
    expect(() => ParsedFills.parse({'a': 1}), throwsFormatException);
  });

  test('ordering is newest first with deterministic ties', () {
    final a = FillModel.fromJson(rawFill(time: 2, tid: 1))!;
    final b = FillModel.fromJson(rawFill(time: 2, tid: 9))!;
    final c = FillModel.fromJson(rawFill(time: 3, tid: 1))!;
    final list = [a, b, c]..sort();
    expect(list, [c, b, a]);
  });
}
