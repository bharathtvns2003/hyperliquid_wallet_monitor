import 'package:wallet_monitor/core/config/json_config.dart';
import 'package:wallet_monitor/core/config/json_fields.dart';
import 'package:wallet_monitor/core/config/template_fill.dart';
import 'package:wallet_monitor/features/watchlist/data/models/watchlist_text/watchlist_tile_text.dart';

// Parsed from watchlist_text.json. Keys must match the JSON.
class WatchlistTextConfig {
  WatchlistTextConfig.fromJson(Json json)
    : title = json.text('title'),
      _configError = json.text('configError'),
      noWallets = json.text('noWallets'),
      tile = WatchlistTileText.fromJson(json.section('tile'));

  static const asset = 'lib/features/watchlist/config/watchlist_text.json';

  final String title;
  final String _configError;
  final String noWallets;
  final WatchlistTileText tile;

  String configError({required String error}) =>
      _configError.fill({'error': error});
}
