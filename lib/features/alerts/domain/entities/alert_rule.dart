import 'package:equatable/equatable.dart';

class AlertRule extends Equatable {
  const AlertRule({
    required this.threshold,
    required this.enabled,
    required this.activatedAt,
  });

  final double threshold; // USD, finite, > 0
  final bool enabled;

  // Exchange ms: the wallet's alert checkpoint when the rule was enabled or
  // its threshold changed. Fills before this don't alert. Exchange time, not
  // device time, so device clock skew can't affect it.
  final int activatedAt;

  @override
  List<Object?> get props => [threshold, enabled, activatedAt];
}
