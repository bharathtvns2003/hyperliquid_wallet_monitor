import 'package:wallet_monitor/core/config/json_config.dart';
import 'package:wallet_monitor/core/config/json_fields.dart';
import 'package:wallet_monitor/core/config/template_fill.dart';
import 'package:wallet_monitor/core/hyperliquid/errors/api_error.dart';
import 'package:wallet_monitor/core/hyperliquid/errors/api_exception.dart';

class CoreApiText {
  CoreApiText.fromJson(Json json)
    : timedOut = json.text('timedOut'),
      unreachable = json.text('unreachable'),
      rateLimited = json.text('rateLimited'),
      _httpError = json.text('httpError'),
      malformed = json.text('malformed');

  final String timedOut;
  final String unreachable;
  final String rateLimited;
  final String _httpError;
  final String malformed;

  String httpError({required int status}) =>
      _httpError.fill({'status': status});

  String of(ApiException e) => switch (e.error) {
    ApiError.timedOut => timedOut,
    ApiError.unreachable => unreachable,
    ApiError.rateLimited => rateLimited,
    ApiError.httpError => httpError(status: e.statusCode ?? 0),
    ApiError.malformed => malformed,
  };
}
