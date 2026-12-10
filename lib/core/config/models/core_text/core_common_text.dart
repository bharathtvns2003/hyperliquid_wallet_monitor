import 'package:wallet_monitor/core/config/json_config.dart';
import 'package:wallet_monitor/core/config/json_fields.dart';

class CoreCommonText {
  CoreCommonText.fromJson(Json json)
    : backToWatchlist = json.text('backToWatchlist'),
      retry = json.text('retry'),
      unknownWallet = json.text('unknownWallet'),
      lastTradePrefix = json.text('lastTradePrefix');

  final String backToWatchlist;
  final String retry;
  final String unknownWallet;
  final String lastTradePrefix;
}
