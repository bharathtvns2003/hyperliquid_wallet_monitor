import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import 'package:wallet_monitor/core/hyperliquid/errors/api_error.dart';
import 'package:wallet_monitor/core/hyperliquid/errors/api_exception.dart';
import 'package:wallet_monitor/core/network/api_log_interceptor.dart';
import 'package:wallet_monitor/core/network/api_response.dart';
import 'package:wallet_monitor/core/network/payload_limit.dart';

/// Shared HTTP transport. Maps transport failures to [ApiException].
/// Endpoint shapes and response parsing stay in the calling repository.
class ApiClient {
  ApiClient({Dio? dio, this.maxPayloadBytes = kMaxPayloadBytes})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              connectTimeout: const Duration(seconds: 15),
              receiveTimeout: const Duration(seconds: 15),
              sendTimeout: const Duration(seconds: 15),
              responseType: ResponseType.plain,
              headers: const {'Content-Type': 'application/json'},
            ),
          ) {
    if (kDebugMode && !_dio.interceptors.any((i) => i is ApiLogInterceptor)) {
      _dio.interceptors.add(ApiLogInterceptor());
    }
  }

  final Dio _dio;
  final int maxPayloadBytes;

  Future<ApiResponse> postJson(
    String url, {
    required Object data,
    Duration timeout = const Duration(seconds: 15),
    CancelToken? cancelToken,
  }) async {
    final sw = Stopwatch()..start();
    try {
      final response = await _dio.post<String>(
        url,
        data: data,
        cancelToken: cancelToken,
        options: Options(receiveTimeout: timeout, sendTimeout: timeout),
      );
      final status = response.statusCode ?? 0;
      if (status == 429) {
        throw const ApiException(ApiError.rateLimited);
      }
      if (status != 200) {
        throw ApiException(ApiError.httpError, statusCode: status);
      }
      final body = response.data ?? '';
      if (body.length > maxPayloadBytes) {
        throw const ApiException(ApiError.malformed);
      }
      return ApiResponse(
        body: body,
        statusCode: status,
        networkMs: sw.elapsedMilliseconds,
      );
    } on ApiException {
      rethrow;
    } on DioException catch (e) {
      throw _mapDio(e);
    } on TimeoutException {
      throw const ApiException(ApiError.timedOut);
    } catch (_) {
      throw const ApiException(ApiError.unreachable);
    }
  }

  ApiException _mapDio(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return const ApiException(ApiError.timedOut);
      case DioExceptionType.badResponse:
        final status = e.response?.statusCode ?? 0;
        if (status == 429) return const ApiException(ApiError.rateLimited);
        return ApiException(ApiError.httpError, statusCode: status);
      case DioExceptionType.cancel:
      case DioExceptionType.connectionError:
      case DioExceptionType.badCertificate:
      case DioExceptionType.unknown:
        return const ApiException(ApiError.unreachable);
    }
  }

  void close() => _dio.close(force: true);
}
