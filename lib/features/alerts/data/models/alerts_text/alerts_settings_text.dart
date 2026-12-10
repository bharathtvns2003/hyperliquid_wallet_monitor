import 'package:wallet_monitor/core/config/json_config.dart';
import 'package:wallet_monitor/core/config/json_fields.dart';
import 'package:wallet_monitor/core/config/template_fill.dart';

class AlertsSettingsText {
  AlertsSettingsText.fromJson(Json json)
    : walletNotConfigured = json.text('walletNotConfigured'),
      _title = json.text('title'),
      _savedFor = json.text('savedFor'),
      savedDisabled = json.text('savedDisabled'),
      enabled = json.text('enabled'),
      thresholdLabel = json.text('thresholdLabel'),
      thresholdPrefix = json.text('thresholdPrefix'),
      previewEmpty = json.text('previewEmpty'),
      _preview = json.text('preview'),
      scopeNote = json.text('scopeNote'),
      save = json.text('save');

  final String walletNotConfigured;
  final String _title;
  final String _savedFor;
  final String savedDisabled;
  final String enabled;
  final String thresholdLabel;
  final String thresholdPrefix;
  final String previewEmpty;
  final String _preview;
  final String scopeNote;
  final String save;

  String title({required String label}) => _title.fill({'label': label});

  String savedFor({required String label}) => _savedFor.fill({'label': label});

  String preview({required String label, required String usd}) =>
      _preview.fill({'label': label, 'usd': usd});
}
