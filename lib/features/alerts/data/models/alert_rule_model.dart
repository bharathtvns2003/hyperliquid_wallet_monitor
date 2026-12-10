import 'package:wallet_monitor/features/alerts/domain/entities/alert_rule.dart';
import 'package:wallet_monitor/features/alerts/domain/rules/threshold_rules.dart';

abstract final class AlertRuleModel {
  static Map<String, Object?> toJson(AlertRule rule) => {
    'threshold': rule.threshold,
    'enabled': rule.enabled,
    'activatedAt': rule.activatedAt,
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
