import 'package:wallet_monitor/core/config/json_config.dart';
import 'package:wallet_monitor/core/config/json_fields.dart';
import 'package:wallet_monitor/features/alerts/domain/entities/threshold_error.dart';

class AlertsValidationText {
  AlertsValidationText.fromJson(Json json)
    : empty = json.text('empty'),
      notPlainNumber = json.text('notPlainNumber'),
      couldNotSave = json.text('couldNotSave'),
      notANumber = json.text('notANumber'),
      notFinite = json.text('notFinite'),
      notPositive = json.text('notPositive'),
      tooLarge = json.text('tooLarge');

  final String empty;
  final String notPlainNumber;
  final String couldNotSave;
  final String notANumber;
  final String notFinite;
  final String notPositive;
  final String tooLarge;

  String of(ThresholdError e) => switch (e) {
    ThresholdError.empty => empty,
    ThresholdError.notPlainNumber => notPlainNumber,
    ThresholdError.notANumber => notANumber,
    ThresholdError.notFinite => notFinite,
    ThresholdError.notPositive => notPositive,
    ThresholdError.tooLarge => tooLarge,
  };
}
