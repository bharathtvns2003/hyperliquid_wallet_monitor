import 'package:wallet_monitor/core/hyperliquid/entities/fill_side.dart';
import 'package:wallet_monitor/features/trades/domain/entities/trade_filters.dart';

abstract final class TradeFiltersModel {
  static TradeFilters fromJson(Object? json) {
    if (json is! Map) return const TradeFilters();
    final symbol = json['symbol'];
    final side = json['side'];
    return TradeFilters(
      symbol: symbol is String && symbol.length <= 20 ? symbol : '',
      side: FillSide.values.where((s) => s.name == side).firstOrNull,
    );
  }

  static Map<String, Object?> toJson(TradeFilters f) => {
    'symbol': f.symbol,
    'side': f.side?.name,
  };
}
