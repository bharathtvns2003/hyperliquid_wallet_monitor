import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import 'package:wallet_monitor/core/hyperliquid/models/parsed_fills.dart';
import 'package:wallet_monitor/core/hyperliquid/rate_limiter.dart';
import 'package:wallet_monitor/core/network/api_client.dart';
import 'package:wallet_monitor/core/network/payload_limit.dart';
import 'package:wallet_monitor/features/trades/data/sources/fills_remote.dart';

Map<String, Object?> rawFill({
  required int time,
  required int tid,
  String coin = 'BTC',
  String px = '100.0',
  String sz = '1.0',
  String side = 'B',
  int oid = 1,
}) => {
  'coin': coin,
  'px': px,
  'sz': sz,
  'side': side,
  'time': time,
  'startPosition': '0',
  'dir': 'Open Long',
  'closedPnl': '0',
  'hash': '0xabc',
  'oid': oid,
  'crossed': true,
  'fee': '0.1',
  'tid': tid,
  'feeToken': 'USDC',
};

/// [handler] returns a JSON-encodable body for 200, or an [int] status code.
ApiClient fakeApiClient(
  FutureOr<Object?> Function(Map<String, dynamic> body) handler, {
  int maxPayloadBytes = kMaxPayloadBytes,
}) {
  final dio = Dio(
    BaseOptions(
      responseType: ResponseType.plain,
      contentType: Headers.jsonContentType,
      validateStatus: (_) => true,
    ),
  );
  dio.httpClientAdapter = _FakeAdapter(handler);
  return ApiClient(dio: dio, maxPayloadBytes: maxPayloadBytes);
}

FillsRemote fakeFillsRemote(
  FutureOr<Object?> Function(Map<String, dynamic> body) handler,
) => FillsRemote(
  client: fakeApiClient(handler),
  limiter: RateLimiter(budgetPerMinute: 1 << 30),
  // No isolate: its start-up time made timed tests flaky on a busy machine.
  decode: (body) async => ParsedFills.parse(jsonDecode(body)),
);

FillsRemote failingFillsRemote({int statusCode = 500}) =>
    fakeFillsRemote((_) => statusCode);

FillsRemote emptyFillsRemote() => fakeFillsRemote((_) => <Object?>[]);

class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this._handler);

  final FutureOr<Object?> Function(Map<String, dynamic> body) _handler;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    final raw = options.data;
    final body = switch (raw) {
      Map<String, dynamic> m => m,
      Map m => Map<String, dynamic>.from(m),
      String s => jsonDecode(s) as Map<String, dynamic>,
      _ => <String, dynamic>{},
    };
    final result = _handler(body);
    if (result is Future<Object?>) {
      return result.then(_bodyFor);
    }
    // Sync handlers complete inline so widget tests don't need runAsync.
    return SynchronousFuture(_bodyFor(result));
  }

  ResponseBody _bodyFor(Object? res) {
    if (res is int) {
      return ResponseBody.fromString(
        'error',
        res,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    }
    return ResponseBody.fromString(
      jsonEncode(res),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
