import 'package:equatable/equatable.dart';

import 'package:wallet_monitor/core/hyperliquid/entities/fill_side.dart';

const int kInboxLimit = 100;

class AlertItem extends Equatable {
  const AlertItem({
    required this.id,
    required this.address,
    required this.label,
    required this.coin,
    required this.side,
    required this.px,
    required this.sz,
    required this.notional,
    required this.threshold,
    required this.fillTime,
    required this.createdAt,
    this.read = false,
  });

  final String id;
  final String address;
  final String label;
  final String coin;
  final FillSide side;
  final String px;
  final String sz;
  final double notional;
  final double threshold;
  final int fillTime;
  final int createdAt;
  final bool read;

  @override
  List<Object?> get props => [id, read];

  AlertItem markedRead() => AlertItem(
    id: id,
    address: address,
    label: label,
    coin: coin,
    side: side,
    px: px,
    sz: sz,
    notional: notional,
    threshold: threshold,
    fillTime: fillTime,
    createdAt: createdAt,
    read: true,
  );
}
