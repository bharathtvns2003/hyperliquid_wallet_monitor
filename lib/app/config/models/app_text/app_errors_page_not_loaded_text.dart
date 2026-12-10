import 'package:wallet_monitor/core/config/json_config.dart';
import 'package:wallet_monitor/core/config/json_fields.dart';

class AppErrorsPageNotLoadedText {
  AppErrorsPageNotLoadedText.fromJson(Json json)
    : title = json.text('title'),
      message = json.text('message');

  final String title;
  final String message;
}
