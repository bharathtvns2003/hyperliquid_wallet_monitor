import 'package:equatable/equatable.dart';

class ApiLogEntry extends Equatable {
  const ApiLogEntry({
    required this.id,
    required this.method,
    required this.url,
    required this.startedAt,
    this.requestHeaders = const {},
    this.requestBody,
    this.statusCode,
    this.responseHeaders = const {},
    this.responseBody,
    this.error,
    this.durationMs,
    this.pending = true,
  });

  final int id;
  final String method;
  final String url;
  final DateTime startedAt;
  final Map<String, String> requestHeaders;
  final String? requestBody;
  final int? statusCode;
  final Map<String, String> responseHeaders;
  final String? responseBody;
  final String? error;
  final int? durationMs;
  final bool pending;

  ApiLogEntry copyWith({
    int? statusCode,
    Map<String, String>? responseHeaders,
    String? responseBody,
    String? error,
    int? durationMs,
    bool? pending,
  }) => ApiLogEntry(
    id: id,
    method: method,
    url: url,
    startedAt: startedAt,
    requestHeaders: requestHeaders,
    requestBody: requestBody,
    statusCode: statusCode ?? this.statusCode,
    responseHeaders: responseHeaders ?? this.responseHeaders,
    responseBody: responseBody ?? this.responseBody,
    error: error ?? this.error,
    durationMs: durationMs ?? this.durationMs,
    pending: pending ?? this.pending,
  );

  @override
  List<Object?> get props => [
    id,
    method,
    url,
    startedAt,
    requestHeaders,
    requestBody,
    statusCode,
    responseHeaders,
    responseBody,
    error,
    durationMs,
    pending,
  ];
}
