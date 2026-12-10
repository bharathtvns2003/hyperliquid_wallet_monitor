import 'package:wallet_monitor/app/config/models/app_text/app_errors_link_not_recognised_text.dart';
import 'package:wallet_monitor/app/config/models/app_text/app_errors_page_not_found_text.dart';
import 'package:wallet_monitor/app/config/models/app_text/app_errors_page_not_loaded_text.dart';
import 'package:wallet_monitor/core/config/json_config.dart';
import 'package:wallet_monitor/core/config/json_fields.dart';

class AppErrorsText {
  AppErrorsText.fromJson(Json json)
    : linkNotRecognised = AppErrorsLinkNotRecognisedText.fromJson(
        json.section('linkNotRecognised'),
      ),
      pageNotFound = AppErrorsPageNotFoundText.fromJson(
        json.section('pageNotFound'),
      ),
      pageNotLoaded = AppErrorsPageNotLoadedText.fromJson(
        json.section('pageNotLoaded'),
      );

  final AppErrorsLinkNotRecognisedText linkNotRecognised;
  final AppErrorsPageNotFoundText pageNotFound;
  final AppErrorsPageNotLoadedText pageNotLoaded;
}
