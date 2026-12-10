import 'package:wallet_monitor/core/config/json_config.dart';
import 'package:wallet_monitor/core/config/json_fields.dart';
import 'package:wallet_monitor/features/alerts/data/models/alerts_text/alerts_details_text.dart';
import 'package:wallet_monitor/features/alerts/data/models/alerts_text/alerts_inbox_text.dart';
import 'package:wallet_monitor/features/alerts/data/models/alerts_text/alerts_settings_text.dart';
import 'package:wallet_monitor/features/alerts/data/models/alerts_text/alerts_validation_text.dart';

// Parsed from alerts_text.json. Keys must match the JSON.
class AlertsTextConfig {
  AlertsTextConfig.fromJson(Json json)
    : inbox = AlertsInboxText.fromJson(json.section('inbox')),
      details = AlertsDetailsText.fromJson(json.section('details')),
      settings = AlertsSettingsText.fromJson(json.section('settings')),
      validation = AlertsValidationText.fromJson(json.section('validation'));

  static const asset = 'lib/features/alerts/config/alerts_text.json';

  final AlertsInboxText inbox;
  final AlertsDetailsText details;
  final AlertsSettingsText settings;
  final AlertsValidationText validation;
}
