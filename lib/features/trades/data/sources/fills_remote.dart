import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'package:wallet_monitor/core/config/environment.dart';
import 'package:wallet_monitor/core/hyperliquid/errors/api_error.dart';
import 'package:wallet_monitor/core/hyperliquid/errors/api_exception.dart';
import 'package:wallet_monitor/core/hyperliquid/models/fetch_result.dart';
import 'package:wallet_monitor/core/hyperliquid/models/parsed_fills.dart';
import 'package:wallet_monitor/core/hyperliquid/rate_limiter.dart';
import 'package:wallet_monitor/core/network/api_client.dart';

// userFills and userFillsByTime both cap here.
const int kFillsPageLimit = 2000;

// Hyperliquid info endpoint calls for wallet fills.
class FillsRemote {
  FillsRemote({required this._client, RateLimiter? limiter})
    : limiter = limiter ?? RateLimiter();

  final ApiClient _client;
  final RateLimiter limiter;


  Future<FetchResult> userFills(String address) =>
      _post({'type': 'userFills', 'user': address, 'aggregateByTime': false});

  // Oldest first, max 2000. The API only keeps the latest 10k fills.
  Future<FetchResult> userFillsByTime(
    String address, {
    required int startTime,
    int? endTime,
  }) => _post({
    'type': 'userFillsByTime',
    'user': address,
    'startTime': startTime,
    'endTime': ?endTime,
    'aggregateByTime': false,
  });

  Future<FetchResult> _post(Map<String, Object?> body) async {
    // Base weight 20 plus 1 per 20 returned items, charged after the response.
    await limiter.acquire(20);
    late final String raw;
    late final int networkMs;
    try {
      final response = await _client.postJson(kInfoEndpoint, data: body);
      raw = response.body;
      networkMs = response.networkMs;
    } on ApiException catch (e) {
      if (e.error == ApiError.rateLimited) {
        limiter.cooldown(const Duration(seconds: 20));
      }
      rethrow;
    }
    final sw = Stopwatch()..start();
    final ParsedFills parsed;
    try {
      parsed = await compute(_decodeFills, raw);
    } catch (_) {
      throw const ApiException(ApiError.malformed);
    }
    limiter.addWeight(parsed.rawCount ~/ 20);
    return FetchResult(
      parsed,
      networkMs: networkMs,
      parseMs: sw.elapsedMilliseconds,
    );
  }
}

ParsedFills _decodeFills(String body) => ParsedFills.parse(jsonDecode(body));
