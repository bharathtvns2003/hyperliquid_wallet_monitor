import 'package:wallet_monitor/core/config/json_config.dart';
import 'package:wallet_monitor/core/config/json_fields.dart';
import 'package:wallet_monitor/core/config/template_fill.dart';

class TradesWalletText {
  TradesWalletText.fromJson(Json json)
    : invalidMessage = json.text('invalidMessage'),
      invalidTitle = json.text('invalidTitle'),
      _notConfigured = json.text('notConfigured'),
      alertSettings = json.text('alertSettings'),
      refresh = json.text('refresh');

  final String invalidMessage;
  final String invalidTitle;
  final String _notConfigured;
  final String alertSettings;
  final String refresh;

  String notConfigured({required String address}) =>
      _notConfigured.fill({'address': address});
}
