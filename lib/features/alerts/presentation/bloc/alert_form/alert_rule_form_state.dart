part of 'alert_rule_form_bloc.dart';

class AlertRuleFormState extends Equatable {
  const AlertRuleFormState({
    required this.input,
    required this.enabled,
    this.error,
    this.status = FormStatus.editing,
  });

  final String input;
  final bool enabled;
  final ThresholdError? error;
  final FormStatus status;

  double? get preview {
    final v = parseThresholdInput(input);
    return validateThreshold(v) == null ? v : null;
  }

  @override
  List<Object?> get props => [input, enabled, error, status];
}
