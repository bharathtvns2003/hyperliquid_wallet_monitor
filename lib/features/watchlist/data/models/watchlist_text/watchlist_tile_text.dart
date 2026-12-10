import 'package:wallet_monitor/core/config/json_config.dart';
import 'package:wallet_monitor/core/config/json_fields.dart';
import 'package:wallet_monitor/core/config/template_fill.dart';

class WatchlistTileText {
  WatchlistTileText.fromJson(Json json)
    : noPerpFills = json.text('noPerpFills'),
      waiting = json.text('waiting'),
      _latestTrade = json.text('latestTrade');

  final String noPerpFills;
  final String waiting;
  final String _latestTrade;

  String latestTrade({
    required String coin,
    required String sz,
    required String px,
    required String usd,
  }) => _latestTrade.fill({'coin': coin, 'sz': sz, 'px': px, 'usd': usd});
}
