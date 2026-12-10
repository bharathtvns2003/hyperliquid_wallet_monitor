import 'package:wallet_monitor/core/config/json_config.dart';
import 'package:wallet_monitor/core/config/json_fields.dart';
import 'package:wallet_monitor/core/config/template_fill.dart';

class AppAlertBannerText {
  AppAlertBannerText.fromJson(Json json)
    : _single = json.text('single'),
      _many = json.text('many'),
      view = json.text('view'),
      inbox = json.text('inbox');

  final String _single;
  final String _many;
  final String view;
  final String inbox;

  String single({
    required String label,
    required String side,
    required String coin,
    required String usd,
  }) => _single.fill({'label': label, 'side': side, 'coin': coin, 'usd': usd});

  String many({required int n}) => _many.fill({'n': n});
}
