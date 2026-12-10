import 'package:wallet_monitor/core/config/json_config.dart';
import 'package:wallet_monitor/core/config/json_fields.dart';

class CoreSideText {
  CoreSideText.fromJson(Json json)
    : buy = json.text('buy'),
      sell = json.text('sell');

  final String buy;
  final String sell;
}
