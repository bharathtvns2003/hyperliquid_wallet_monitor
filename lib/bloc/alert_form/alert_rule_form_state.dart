part of 'alert_rule_form_bloc.dart';

enum FormStatus { editing, saving, saved }

class AlertRuleFormState extends Equatable {
  const AlertRuleFormState({
    required this.input,
    required this.enabled,
    this.error,
    this.status = FormStatus.editing,
  });

  final String input;
  final bool enabled;
  final String? error;
  final FormStatus status;

  /// The parsed threshold if the input is currently valid.
  double? get preview {
    final v = parseThresholdInput(input);
    return validateThreshold(v) == null ? v : null;
  }

  @override
  List<Object?> get props => [input, enabled, error, status];
}
