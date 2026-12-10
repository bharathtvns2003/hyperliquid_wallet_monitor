import 'package:wallet_monitor/core/config/json_config.dart';
import 'package:wallet_monitor/core/config/json_fields.dart';
import 'package:wallet_monitor/core/config/template_fill.dart';

class ConnectionBannerText {
  ConnectionBannerText.fromJson(Json json)
    : connecting = json.text('connecting'),
      offline = json.text('offline'),
      connectionLost = json.text('connectionLost'),
      _disconnected = json.text('disconnected');

  final String connecting;
  final String offline;
  final String connectionLost;
  final String _disconnected;

  String disconnected({required String reason}) =>
      _disconnected.fill({'reason': reason});
}
