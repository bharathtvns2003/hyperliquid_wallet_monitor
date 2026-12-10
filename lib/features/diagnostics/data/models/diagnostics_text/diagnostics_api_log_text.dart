import 'package:wallet_monitor/core/config/json_config.dart';
import 'package:wallet_monitor/core/config/json_fields.dart';
import 'package:wallet_monitor/core/config/template_fill.dart';

class DiagnosticsApiLogText {
  DiagnosticsApiLogText.fromJson(Json json)
    : title = json.text('title'),
      open = json.text('open'),
      close = json.text('close'),
      clear = json.text('clear'),
      empty = json.text('empty'),
      pending = json.text('pending'),
      requestHeaders = json.text('requestHeaders'),
      request = json.text('request'),
      responseHeaders = json.text('responseHeaders'),
      response = json.text('response'),
      error = json.text('error'),
      _status = json.text('status'),
      _statusPending = json.text('statusPending'),
      _duration = json.text('duration');

  final String title;
  final String open;
  final String close;
  final String clear;
  final String empty;
  final String pending;
  final String requestHeaders;
  final String request;
  final String responseHeaders;
  final String response;
  final String error;
  final String _status;
  final String _statusPending;
  final String _duration;

  String status({required String method, required int status}) =>
      _status.fill({'method': method, 'status': status});

  String statusPending({required String method}) =>
      _statusPending.fill({'method': method});

  String duration({required int n}) => _duration.fill({'n': n});
}
