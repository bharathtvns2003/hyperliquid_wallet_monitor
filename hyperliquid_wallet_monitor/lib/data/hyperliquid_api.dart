import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../config/wallet_config.dart';
import '../core/rate_limiter.dart';
import 'fill.dart';

/// Max fills returned by a single userFills / userFillsByTime response.
const int kFillsPageLimit = 2000;

class ApiException implements Exception {
  ApiException(this.message, {this.rateLimited = false});
  final String message;
  final bool rateLimited;
  @override
  String toString() => message;
}

class FetchResult {
  FetchResult(this.fills, {required this.networkMs, required this.parseMs});
  final ParsedFills fills;

  /// Time from sending the request to receiving the full body.
  final int networkMs;

  /// JSON decode + validation time.
  final int parseMs;
}

/// Read-only client for https://api.hyperliquid.xyz/info.
class HyperliquidApi {
  HyperliquidApi({http.Client? client, RateLimiter? limiter})
    : _client = client ?? http.Client(),
      limiter = limiter ?? RateLimiter();

  final http.Client _client;
  final RateLimiter limiter;

  /// Most recent fills (up to 2000), newest first.
  Future<FetchResult> userFills(String address) =>
      _post({'type': 'userFills', 'user': address, 'aggregateByTime': false});

  /// Fills with startTime <= time <= endTime, oldest first, at most 2000.
  /// Only the 10000 most recent fills of a user are available.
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
    final sw = Stopwatch()..start();
    http.Response response;
    try {
      response = await _client
          .post(
            Uri.parse(kInfoEndpoint),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 15));
    } on TimeoutException {
      throw ApiException('Hyperliquid request timed out');
    } catch (e) {
      throw ApiException('Network error: unable to reach Hyperliquid');
    }
    final networkMs = sw.elapsedMilliseconds;
    if (response.statusCode == 429) {
      limiter.cooldown(const Duration(seconds: 20));
      throw ApiException(
        'Rate limited by Hyperliquid; retrying later',
        rateLimited: true,
      );
    }
    if (response.statusCode != 200) {
      throw ApiException('Hyperliquid returned HTTP ${response.statusCode}');
    }
    sw.reset();
    final ParsedFills parsed;
    try {
      parsed = await compute(_decodeFills, response.body);
    } on FormatException {
      throw ApiException('Malformed response from Hyperliquid');
    } catch (_) {
      throw ApiException('Malformed response from Hyperliquid');
    }
    limiter.addWeight(parsed.rawCount ~/ 20);
    return FetchResult(
      parsed,
      networkMs: networkMs,
      parseMs: sw.elapsedMilliseconds,
    );
  }

  void close() => _client.close();
}

ParsedFills _decodeFills(String body) => ParsedFills.parse(jsonDecode(body));
