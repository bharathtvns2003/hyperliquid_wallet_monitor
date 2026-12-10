import 'dart:convert';

import 'package:dio/dio.dart';

import 'package:wallet_monitor/core/network/api_log_store.dart';

const _startKey = 'apiLogStartMs';
const _idKey = 'apiLogId';

/// Records request headers/body and response (or error) into [ApiLogStore].
class ApiLogInterceptor extends Interceptor {
  ApiLogInterceptor({ApiLogStore? store})
    : _store = store ?? ApiLogStore.instance;

  final ApiLogStore _store;

  static const maxBodyChars = 20000;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    options.extra[_startKey] = DateTime.now().millisecondsSinceEpoch;
    options.extra[_idKey] = _store.begin(
      method: options.method,
      url: options.uri.toString(),
      requestHeaders: _stringHeaders(options.headers),
      requestBody: _encodeBody(options.data),
    );
    handler.next(options);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    final options = response.requestOptions;
    final id = options.extra[_idKey] as int?;
    if (id != null) {
      final start =
          options.extra[_startKey] as int? ??
          DateTime.now().millisecondsSinceEpoch;
      _store.complete(
        id,
        statusCode: response.statusCode,
        responseHeaders: _stringHeaders(response.headers.map),
        responseBody: _encodeBody(response.data),
        durationMs: DateTime.now().millisecondsSinceEpoch - start,
      );
    }
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final options = err.requestOptions;
    final id = options.extra[_idKey] as int?;
    if (id != null) {
      final start =
          options.extra[_startKey] as int? ??
          DateTime.now().millisecondsSinceEpoch;
      final response = err.response;
      _store.complete(
        id,
        statusCode: response?.statusCode,
        responseHeaders: response == null
            ? null
            : _stringHeaders(response.headers.map),
        responseBody: response == null ? null : _encodeBody(response.data),
        error: err.message ?? err.type.name,
        durationMs: DateTime.now().millisecondsSinceEpoch - start,
      );
    }
    handler.next(err);
  }

  static Map<String, String> _stringHeaders(Map<dynamic, dynamic> raw) {
    final out = <String, String>{};
    raw.forEach((key, value) {
      if (value is Iterable) {
        out['$key'] = value.map((e) => '$e').join(', ');
      } else {
        out['$key'] = '$value';
      }
    });
    return out;
  }

  static String? _encodeBody(Object? data) {
    if (data == null) return null;
    if (data is String) return _truncate(_prettyJsonString(data) ?? data);
    try {
      return _truncate(const JsonEncoder.withIndent('  ').convert(data));
    } catch (_) {
      return _truncate('$data');
    }
  }

  static String? _prettyJsonString(String raw) {
    try {
      final decoded = jsonDecode(raw);
      return const JsonEncoder.withIndent('  ').convert(decoded);
    } catch (_) {
      return null;
    }
  }

  static String _truncate(String s) {
    if (s.length <= maxBodyChars) return s;
    return '${s.substring(0, maxBodyChars)}\n… truncated';
  }
}
