import 'package:wallet_monitor/core/config/json_config.dart';
import 'package:wallet_monitor/core/config/json_fields.dart';

class TradesFiltersText {
  TradesFiltersText.fromJson(Json json)
    : symbolHint = json.text('symbolHint'),
      symbol = json.text('symbol'),
      clear = json.text('clear'),
      all = json.text('all'),
      buy = json.text('buy'),
      sell = json.text('sell');

  final String symbolHint;
  final String symbol;
  final String clear;
  final String all;
  final String buy;
  final String sell;
}
