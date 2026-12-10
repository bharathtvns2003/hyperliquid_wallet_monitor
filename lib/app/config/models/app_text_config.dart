import 'package:wallet_monitor/app/config/models/app_text/app_alert_banner_text.dart';
import 'package:wallet_monitor/app/config/models/app_text/app_errors_text.dart';
import 'package:wallet_monitor/core/config/json_config.dart';
import 'package:wallet_monitor/core/config/json_fields.dart';

// Parsed from app_text.json. Keys must match the JSON.
class AppTextConfig {
  AppTextConfig.fromJson(Json json)
    : title = json.text('title'),
      alertBanner = AppAlertBannerText.fromJson(json.section('alertBanner')),
      errors = AppErrorsText.fromJson(json.section('errors'));

  static const asset = 'lib/app/config/app_text.json';

  final String title;
  final AppAlertBannerText alertBanner;
  final AppErrorsText errors;
}
