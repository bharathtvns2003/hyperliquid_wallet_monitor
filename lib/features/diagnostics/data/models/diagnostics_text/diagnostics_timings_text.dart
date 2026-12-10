import 'package:wallet_monitor/core/config/json_config.dart';
import 'package:wallet_monitor/core/config/json_fields.dart';
import 'package:wallet_monitor/core/config/template_fill.dart';

class DiagnosticsTimingsText {
  DiagnosticsTimingsText.fromJson(Json json)
    : title = json.text('title'),
      empty = json.text('empty'),
      _entry = json.text('entry');

  final String title;
  final String empty;
  final String _entry;

  String entry({required String label, required String detail}) =>
      _entry.fill({'label': label, 'detail': detail});
}
