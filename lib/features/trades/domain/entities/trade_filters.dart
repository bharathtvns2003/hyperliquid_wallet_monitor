import 'package:equatable/equatable.dart';

import 'package:wallet_monitor/core/hyperliquid/entities/fill_side.dart';

class TradeFilters extends Equatable {
  const TradeFilters({this.symbol = '', this.side});

  final String symbol; // uppercased; empty = any
  final FillSide? side; // null = both

  @override
  List<Object?> get props => [symbol, side];
}
