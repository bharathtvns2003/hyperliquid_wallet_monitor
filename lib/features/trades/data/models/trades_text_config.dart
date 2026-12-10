import 'package:wallet_monitor/core/config/json_config.dart';
import 'package:wallet_monitor/core/config/json_fields.dart';
import 'package:wallet_monitor/features/trades/data/models/trades_text/trades_filters_text.dart';
import 'package:wallet_monitor/features/trades/data/models/trades_text/trades_gaps_text.dart';
import 'package:wallet_monitor/features/trades/data/models/trades_text/trades_list_text.dart';
import 'package:wallet_monitor/features/trades/data/models/trades_text/trades_timings_text.dart';
import 'package:wallet_monitor/features/trades/data/models/trades_text/trades_wallet_text.dart';

// Parsed from trades_text.json. Keys must match the JSON.
class TradesTextConfig {
  TradesTextConfig.fromJson(Json json)
    : wallet = TradesWalletText.fromJson(json.section('wallet')),
      filters = TradesFiltersText.fromJson(json.section('filters')),
      list = TradesListText.fromJson(json.section('list')),
      gaps = TradesGapsText.fromJson(json.section('gaps')),
      timings = TradesTimingsText.fromJson(json.section('timings'));

  static const asset = 'lib/features/trades/config/trades_text.json';

  final TradesWalletText wallet;
  final TradesFiltersText filters;
  final TradesListText list;
  final TradesGapsText gaps;
  final TradesTimingsText timings;
}
