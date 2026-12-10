import 'package:wallet_monitor/core/config/json_config.dart';
import 'package:wallet_monitor/core/config/json_fields.dart';
import 'package:wallet_monitor/core/config/models/core_text/core_api_text.dart';
import 'package:wallet_monitor/core/config/models/core_text/core_common_text.dart';
import 'package:wallet_monitor/core/config/models/core_text/core_relative_time_text.dart';
import 'package:wallet_monitor/core/config/models/core_text/core_side_text.dart';
import 'package:wallet_monitor/core/config/models/core_text/core_socket_text.dart';
import 'package:wallet_monitor/core/config/models/core_text/core_wallet_config_text.dart';

// Parsed from core_text.json. Keys must match the JSON.
class CoreTextConfig {
  CoreTextConfig.fromJson(Json json)
    : common = CoreCommonText.fromJson(json.section('common')),
      side = CoreSideText.fromJson(json.section('side')),
      relativeTime = CoreRelativeTimeText.fromJson(
        json.section('relativeTime'),
      ),
      walletConfig = CoreWalletConfigText.fromJson(
        json.section('walletConfig'),
      ),
      api = CoreApiText.fromJson(json.section('api')),
      socket = CoreSocketText.fromJson(json.section('socket'));

  static const asset = 'lib/core/config/core_text.json';

  final CoreCommonText common;
  final CoreSideText side;
  final CoreRelativeTimeText relativeTime;
  final CoreWalletConfigText walletConfig;
  final CoreApiText api;
  final CoreSocketText socket;
}
