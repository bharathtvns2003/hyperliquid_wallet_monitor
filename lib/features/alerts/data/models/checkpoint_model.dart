import 'package:wallet_monitor/features/alerts/domain/entities/alert_checkpoint.dart';

abstract final class CheckpointModel {
  static Map<String, Object?> toJson(AlertCheckpoint c) => {
    't': c.time,
    'k': c.keys.toList(),
  };

  static AlertCheckpoint? fromJson(Object? json) {
    if (json is! Map) return null;
    final t = json['t'];
    final k = json['k'];
    if (t is! int || k is! List) return null;
    return AlertCheckpoint(t, k.whereType<String>().take(500).toSet());
  }
}
