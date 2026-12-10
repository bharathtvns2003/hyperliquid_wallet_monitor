import 'package:equatable/equatable.dart';

import '../../data/fill.dart';

const int kInboxLimit = 100;

/// Upper bound to keep thresholds meaningful and JSON-safe.
const double kMaxThreshold = 1e12;

class AlertRule extends Equatable {
  const AlertRule({
    required this.threshold,
    required this.enabled,
    required this.activatedAt,
  });

  /// Minimum notional in USD. Always finite and > 0.
  final double threshold;
  final bool enabled;

  /// Device time (ms) when the rule was last enabled or its threshold changed
  /// while enabled. Fills executed before this never alert.
  final int activatedAt;

  @override
  List<Object?> get props => [threshold, enabled, activatedAt];

  Map<String, Object?> toJson() => {
    'threshold': threshold,
    'enabled': enabled,
    'activatedAt': activatedAt,
  };

  static AlertRule? fromJson(Object? json) {
    if (json is! Map) return null;
    final t = json['threshold'];
    final e = json['enabled'];
    final a = json['activatedAt'];
    if (t is! num || e is! bool || a is! int) return null;
    final threshold = t.toDouble();
    if (validateThreshold(threshold) != null) return null;
    return AlertRule(threshold: threshold, enabled: e, activatedAt: a);
  }
}

/// Returns an error message, or null if [value] is a valid threshold.
String? validateThreshold(double? value) {
  if (value == null) return 'Enter a number';
  if (!value.isFinite) return 'Threshold must be a finite number';
  if (value <= 0) return 'Threshold must be greater than zero';
  if (value > kMaxThreshold) return 'Threshold is unrealistically large';
  return null;
}

/// Parses user input such as "10000", "10,000" or "$10,000.50".
double? parseThresholdInput(String input) {
  final cleaned = input.trim().replaceAll(',', '').replaceFirst(r'$', '');
  if (cleaned.isEmpty) return null;
  if (!RegExp(r'^\d+(\.\d+)?$').hasMatch(cleaned)) return null;
  return double.tryParse(cleaned);
}

/// High-water mark of fills already observed on the live stream for one
/// (profile, wallet).
///
/// [time] is the newest fill time processed and [keys] are the dedupe keys of
/// every processed fill at exactly that millisecond (several fills commonly
/// share one timestamp). A fill is unprocessed iff its time is later than
/// [time], or equal to it with a key not in [keys]. Fills arrive in time
/// order, so this bounded record is enough to reject redeliveries after a
/// reconnect or relaunch.
class AlertCheckpoint {
  AlertCheckpoint(this.time, Set<String> keys) : keys = Set.of(keys);

  int time;
  final Set<String> keys;

  bool isProcessed(Fill f) =>
      f.time < time || (f.time == time && keys.contains(f.key));

  /// Returns true if the checkpoint changed.
  bool advance(Fill f) {
    if (f.time > time) {
      time = f.time;
      keys
        ..clear()
        ..add(f.key);
      return true;
    }
    if (f.time == time) return keys.add(f.key);
    return false;
  }

  Map<String, Object?> toJson() => {'t': time, 'k': keys.toList()};

  static AlertCheckpoint? fromJson(Object? json) {
    if (json is! Map) return null;
    final t = json['t'];
    final k = json['k'];
    if (t is! int || k is! List) return null;
    return AlertCheckpoint(t, k.whereType<String>().take(500).toSet());
  }
}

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

  Map<String, Object?> toJson() => {
    'id': id,
    'address': address,
    'label': label,
    'coin': coin,
    'side': side == FillSide.buy ? 'B' : 'A',
    'px': px,
    'sz': sz,
    'notional': notional,
    'threshold': threshold,
    'fillTime': fillTime,
    'createdAt': createdAt,
    'read': read,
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
