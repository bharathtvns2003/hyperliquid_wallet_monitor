import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:wallet_monitor/core/utils/event_transformers.dart';
import 'package:wallet_monitor/features/alerts/data/repositories/alerts_repository.dart';
import 'package:wallet_monitor/features/alerts/domain/entities/alert_rule.dart';
import 'package:wallet_monitor/features/alerts/domain/entities/threshold_error.dart';
import 'package:wallet_monitor/features/alerts/domain/rules/threshold_rules.dart';

export 'package:wallet_monitor/features/alerts/domain/entities/threshold_error.dart';

part 'alert_form_status.dart';
part 'alert_rule_form_event.dart';
part 'alert_rule_form_state.dart';

class AlertRuleFormBloc extends Bloc<AlertRuleFormEvent, AlertRuleFormState> {
  AlertRuleFormBloc({
    required AlertsRepository repository,
    required this.address,
  }) : _repository = repository,
       super(_initial(repository.ruleFor(address))) {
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
    // droppable: ignore Save taps while a write is in flight.
    on<AlertRuleSubmitted>(_onSubmitted, transformer: droppable());
  }

  final AlertsRepository _repository;
  final String address;

  static AlertRuleFormState _initial(AlertRule? rule) => AlertRuleFormState(
    input: rule == null ? '' : _formatInput(rule.threshold),
    enabled: rule?.enabled ?? false,
  );

  // 10000.0 should show up as "10000", not "10000.0".
  static String _formatInput(double n) {
    if (n == n.truncateToDouble()) return n.toStringAsFixed(0);
    return n.toString();
  }

  Future<void> _onSubmitted(
    AlertRuleSubmitted event,
    Emitter<AlertRuleFormState> emit,
  ) async {
    final text = state.input.trim();
    if (text.isEmpty) {
      _fail(emit, ThresholdError.empty);
      return;
    }

    final value = parseThresholdInput(state.input);
    if (value == null) {
      _fail(emit, ThresholdError.notPlainNumber);
      return;
    }

    final problem = validateThreshold(value);
    if (problem != null) {
      _fail(emit, problem);
      return;
    }

    final saved = await _repository.saveRule(
      address: address,
      threshold: value,
      enabled: state.enabled,
    );
    if (isClosed) return;
    if (!saved) {
      emit(
        AlertRuleFormState(
          input: state.input,
          enabled: state.enabled,
          status: FormStatus.saveFailed,
        ),
      );
      return;
    }

    // Have to leave `saved` first. Saving the same rule again otherwise
    // doesn't change status, and the snackbar never shows.
    emit(AlertRuleFormState(input: state.input, enabled: state.enabled));
    emit(
      AlertRuleFormState(
        input: state.input,
        enabled: state.enabled,
        status: FormStatus.saved,
      ),
    );
  }

  void _fail(Emitter<AlertRuleFormState> emit, ThresholdError error) {
    emit(
      AlertRuleFormState(
        input: state.input,
        enabled: state.enabled,
        error: error,
      ),
    );
  }
}
