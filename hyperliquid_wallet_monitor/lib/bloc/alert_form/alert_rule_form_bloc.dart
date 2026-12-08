import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../alerts/alerts_bloc.dart';

part 'alert_rule_form_event.dart';
part 'alert_rule_form_state.dart';

/// Edits one wallet's alert rule; validated rules are sent to [AlertsBloc].
class AlertRuleFormBloc extends Bloc<AlertRuleFormEvent, AlertRuleFormState> {
  AlertRuleFormBloc({required AlertsBloc alerts, required this.address})
    : _alerts = alerts,
      super(_initial(alerts.state.ruleFor(address))) {
    on<AlertRuleInputChanged>(
      (event, emit) =>
          emit(AlertRuleFormState(input: event.input, enabled: state.enabled)),
    );
    on<AlertRuleEnabledChanged>(
      (event, emit) => emit(
        AlertRuleFormState(
          input: state.input,
          enabled: event.enabled,
          error: state.error,
        ),
      ),
    );
    on<AlertRuleSubmitted>(_onSubmitted);
  }

  final AlertsBloc _alerts;
  final String address;

  static AlertRuleFormState _initial(AlertRule? rule) => AlertRuleFormState(
    input: rule == null ? '' : _formatInput(rule.threshold),
    enabled: rule?.enabled ?? true,
  );

  static String _formatInput(double v) =>
      v == v.truncateToDouble() ? v.toStringAsFixed(0) : v.toString();

  void _onSubmitted(
    AlertRuleSubmitted event,
    Emitter<AlertRuleFormState> emit,
  ) {
    final value = parseThresholdInput(state.input);
    final error = state.input.trim().isEmpty
        ? 'Enter a threshold'
        : value == null
        ? 'Enter a plain number, e.g. 10000 or 10,000.50'
        : validateThreshold(value);
    if (error != null) {
      emit(
        AlertRuleFormState(
          input: state.input,
          enabled: state.enabled,
          error: error,
        ),
      );
      return;
    }
    _alerts.add(
      AlertRuleSaved(
        address: address,
        threshold: value!,
        enabled: state.enabled,
      ),
    );
    // Reset first so saving the same values again still notifies listeners.
    emit(AlertRuleFormState(input: state.input, enabled: state.enabled));
    emit(
      AlertRuleFormState(
        input: state.input,
        enabled: state.enabled,
        status: FormStatus.saved,
      ),
    );
  }
}
