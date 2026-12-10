import 'package:wallet_monitor/core/config/json_config.dart';
import 'package:wallet_monitor/core/config/json_fields.dart';
import 'package:wallet_monitor/core/config/template_fill.dart';

class AlertsDetailsText {
  AlertsDetailsText.fromJson(Json json)
    : _title = json.text('title'),
      wallet = json.text('wallet'),
      address = json.text('address'),
      side = json.text('side'),
      size = json.text('size'),
      price = json.text('price'),
      value = json.text('value'),
      threshold = json.text('threshold'),
      tradedAt = json.text('tradedAt'),
      alertedAt = json.text('alertedAt'),
      openWallet = json.text('openWallet'),
      editRule = json.text('editRule');

  final String _title;
  final String wallet;
  final String address;
  final String side;
  final String size;
  final String price;
  final String value;
  final String threshold;
  final String tradedAt;
  final String alertedAt;
  final String openWallet;
  final String editRule;

  String title({required String coin}) => _title.fill({'coin': coin});
}
