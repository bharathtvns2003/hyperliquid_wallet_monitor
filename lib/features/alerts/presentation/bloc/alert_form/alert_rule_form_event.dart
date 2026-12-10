part of 'alert_rule_form_bloc.dart';

sealed class AlertRuleFormEvent extends Equatable {
  const AlertRuleFormEvent();

  @override
  List<Object?> get props => [];
}

final class AlertRuleInputChanged extends AlertRuleFormEvent {
  const AlertRuleInputChanged(this.input);
  final String input;

  @override
  List<Object?> get props => [input];
}

final class AlertRuleEnabledChanged extends AlertRuleFormEvent {
  const AlertRuleEnabledChanged(this.enabled);
  final bool enabled;

  @override
  List<Object?> get props => [enabled];
}

final class AlertRuleSubmitted extends AlertRuleFormEvent {
  const AlertRuleSubmitted();
}
