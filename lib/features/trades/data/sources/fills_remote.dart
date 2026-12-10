import 'dart:convert';

import 'package:dio/dio.dart' show CancelToken;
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
  FillsRemote({
    required this._client,
    RateLimiter? limiter,
    Future<ParsedFills> Function(String body)? decode,
    this.deadline = const Duration(seconds: 30),
  }) : limiter = limiter ?? RateLimiter(),
       _decode = decode ?? ((body) => compute(_decodeFills, body));

  final ApiClient _client;
  final RateLimiter limiter;
  // Off the UI thread by default. Tests decode inline to stay deterministic.
  final Future<ParsedFills> Function(String body) _decode;
  // Ceiling on one request, so nothing waiting on it can wait forever.
  final Duration deadline;
  // One token per request, so a single request can be aborted on its own.
  final Set<CancelToken> _live = {};
  final Map<String, _SharedFetch> _latest = {};

  // Abort requests in flight, and drop ones still waiting on the limiter.
  void cancelPending() {
    for (final t in List.of(_live)) {
      t.cancel();
    }
    _live.clear();
    _latest.clear();
  }

  // On resume the refresh and the gap recovery both want the latest page.
  // Asking while one is in flight joins it instead of spending weight twice.
  //
  // A caller that may lose interest passes [abandon]. When it completes, that
  // caller lets go. The request is aborted only once every caller has let go,
  // so leaving a screen cannot cancel a gap recovery that joined the request.
  // A caller without [abandon] holds the request until it finishes.
  Future<FetchResult> userFills(String address, {Future<void>? abandon}) {
    var shared = _latest[address];
    if (shared == null) {
      final token = CancelToken();
      final s = shared = _SharedFetch(token);
      s.future =
          _post({
            'type': 'userFills',
            'user': address,
            'aggregateByTime': false,
          }, cancel: token).whenComplete(() {
            s.done = true;
            if (identical(_latest[address], s)) _latest.remove(address);
          });
      _latest[address] = s;
    }
    final s = shared;
    s.holders++;
    abandon?.then((_) {
      s.holders--;
      if (s.holders > 0 || s.done) return;
      if (identical(_latest[address], s)) _latest.remove(address);
      s.token.cancel();
    });
    return s.future;
  }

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

  Future<FetchResult> _post(
    Map<String, Object?> body, {
    CancelToken? cancel,
  }) async {
    // Base weight 20 plus 1 per 20 returned items, charged after the response.
    final token = cancel ?? CancelToken();
    _live.add(token);
    late final String raw;
    late final int networkMs;
    try {
      await limiter.acquire(20);
      if (token.isCancelled) throw const ApiException(ApiError.unreachable);
      final response = await _client
          .postJson(kInfoEndpoint, data: body, cancelToken: token)
          .timeout(
            deadline,
            onTimeout: () => throw const ApiException(ApiError.timedOut),
          );
      raw = response.body;
      networkMs = response.networkMs;
    } on ApiException catch (e) {
      if (e.error == ApiError.rateLimited) {
        limiter.cooldown(const Duration(seconds: 20));
      }
      rethrow;
    } finally {
      _live.remove(token);
    }
    final sw = Stopwatch()..start();
    final ParsedFills parsed;
    try {
      parsed = await _decode(raw);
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

// One in-flight latest-page request and how many callers still want it.
class _SharedFetch {
  _SharedFetch(this.token);

  final CancelToken token;
  late final Future<FetchResult> future;
  int holders = 0;
  bool done = false;
}

ParsedFills _decodeFills(String body) => ParsedFills.parse(jsonDecode(body));
