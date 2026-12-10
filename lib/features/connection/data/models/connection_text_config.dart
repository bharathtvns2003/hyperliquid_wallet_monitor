import 'package:wallet_monitor/core/config/json_config.dart';
import 'package:wallet_monitor/core/config/json_fields.dart';
import 'package:wallet_monitor/features/connection/data/models/connection_text/connection_badge_text.dart';
import 'package:wallet_monitor/features/connection/data/models/connection_text/connection_banner_text.dart';

// Parsed from connection_text.json. Keys must match the JSON.
class ConnectionTextConfig {
  ConnectionTextConfig.fromJson(Json json)
    : badge = ConnectionBadgeText.fromJson(json.section('badge')),
      banner = ConnectionBannerText.fromJson(json.section('banner'));

  static const asset = 'lib/features/connection/config/connection_text.json';

  final ConnectionBadgeText badge;
  final ConnectionBannerText banner;
}
