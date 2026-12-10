import 'package:wallet_monitor/core/hyperliquid/entities/fill_side.dart';
import 'package:wallet_monitor/features/alerts/domain/entities/alert_item.dart';

abstract final class AlertItemModel {
  static Map<String, Object?> toJson(AlertItem a) => {
    'id': a.id,
    'address': a.address,
    'label': a.label,
    'coin': a.coin,
    'side': a.side == FillSide.buy ? 'B' : 'A',
    'px': a.px,
    'sz': a.sz,
    'notional': a.notional,
    'threshold': a.threshold,
    'fillTime': a.fillTime,
    'createdAt': a.createdAt,
    'read': a.read,
  };

  static AlertItem? fromJson(Object? json) {
    if (json is! Map) return null;
    try {
      final side = json['side'];
      return AlertItem(
        id: json['id'] as String,
        address: json['address'] as String,
        label: json['label'] as String,
        coin: json['coin'] as String,
        side: side == 'B' ? FillSide.buy : FillSide.sell,
        px: json['px'] as String,
        sz: json['sz'] as String,
        notional: (json['notional'] as num).toDouble(),
        threshold: (json['threshold'] as num).toDouble(),
        fillTime: json['fillTime'] as int,
        createdAt: json['createdAt'] as int,
        read: json['read'] as bool,
      );
    } catch (_) {
      return null;
    }
  }
}
