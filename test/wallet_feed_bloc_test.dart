import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:wallet_monitor/bloc/wallet_feed/wallet_feed_bloc.dart';
import 'package:wallet_monitor/config/wallets.dart';
import 'package:wallet_monitor/core/rate_limiter.dart';
import 'package:wallet_monitor/data/fill.dart';
import 'package:wallet_monitor/data/hyperliquid_api.dart';

import 'helpers.dart';

const addr = '0xf5d81a135f756ca16544e53c20fc20643ec3ad53';
const wallet = WalletInfo(label: 'T1', address: addr);

/// Fills with times [from, to] (inclusive), tid == time.
List<Map<String, Object?>> range(int from, int to) => [
  for (var t = from; t <= to; t++) rawFill(time: t, tid: t),
];

ParsedFills parsed(List<Map<String, Object?>> raw) => ParsedFills.parse(raw);

class FakeServer {
  final requests = <Map<String, dynamic>>[];
  FutureOr<Object?> Function(Map<String, dynamic> body)? handler;

  HyperliquidApi api() => HyperliquidApi(
    limiter: RateLimiter(budgetPerMinute: 1 << 30),
    client: MockClient((req) async {
      final body = jsonDecode(req.body) as Map<String, dynamic>;
      requests.add(body);
      final res = await handler!(body);
      if (res is int) return http.Response('error', res);
      return http.Response(jsonEncode(res), 200);
    }),
  );
}

/// Longer than the live-fill flush interval so throttled emissions land.
Future<void> settle() =>
    Future<void>.delayed(const Duration(milliseconds: 250));

void main() {
  late FakeServer server;
  late WalletFeedBloc feed;

  setUp(() {
    server = FakeServer();
    feed = WalletFeedBloc(wallet: wallet, api: server.api());
  });

  tearDown(() => feed.close());

  void snapshot(int from, int to, int conn) =>
      feed.add(WalletFeedSnapshotReceived(parsed(range(from, to)), conn));

  test('history and snapshot overlap merges without duplicates', () async {
    server.handler = (b) => range(1, 100).reversed.toList();
    snapshot(71, 100, 1);
    feed.add(const WalletFeedAttached());
    await settle();
    expect(feed.state.historyStatus, HistoryStatus.loaded);
    expect(feed.state.fills.length, 100);
    expect(feed.state.fills.first.time, 100);
    expect(feed.state.fills.map((f) => f.key).toSet().length, 100);
    expect(feed.state.gaps, isEmpty);

    // Live fill plus a duplicate of an existing one.
    feed.add(
      WalletFeedLiveReceived(
        parsed([rawFill(time: 101, tid: 101), rawFill(time: 100, tid: 100)]),
        1,
      ),
    );
    await settle();
    expect(feed.state.fills.length, 101);
    expect(feed.state.fills.first.time, 101);
  });

  test('live messages from a previous connection are ignored', () async {
    snapshot(1, 10, 1);
    feed.add(const WalletFeedSocketDown());
    snapshot(1, 10, 2);
    feed.add(WalletFeedLiveReceived(parsed([rawFill(time: 11, tid: 11)]), 1));
    await settle();
    expect(feed.state.fills.length, 10);
  });

  test('reconnect gap is recovered from history while viewed', () async {
    server.handler = (b) => range(1, 100).reversed.toList();
    feed.add(const WalletFeedAttached());
    await settle();
    snapshot(71, 100, 1);
    feed.add(const WalletFeedSocketDown());
    await settle();

    // 200 fills happened while disconnected; the new snapshot starts at 271.
    server.handler = (b) => range(101, 300).reversed.toList();
    snapshot(271, 300, 2);
    await settle();
    expect(feed.state.gaps, isEmpty);
    expect(feed.state.syncStatus, SyncStatus.live);
    expect(feed.state.fills.length, 300);
  });

  test('unrecoverable gap is reported, not hidden', () async {
    server.handler = (b) => range(1, 100).reversed.toList();
    feed.add(const WalletFeedAttached());
    await settle();
    snapshot(71, 100, 1);
    feed.add(const WalletFeedSocketDown());
    await settle();
    server.handler = (b) => 500;
    snapshot(271, 300, 2);
    await settle();
    expect(feed.state.gaps.length, 1);
    expect(feed.state.gaps.single.from, 100);
    expect(feed.state.gaps.single.to, 271);
    expect(feed.state.gaps.single.reason, contains('Could not recover'));

    server.handler = (b) => range(100, 271);
    feed.add(const WalletFeedGapRetryRequested());
    await settle();
    expect(feed.state.gaps, isEmpty);
  });

  test('not-viewed wallet with a gap re-anchors on the snapshot', () async {
    snapshot(1, 30, 1);
    feed.add(const WalletFeedSocketDown());
    snapshot(500, 529, 2);
    await settle();
    expect(feed.state.fills.length, 30);
    expect(feed.state.fills.last.time, 500);
    expect(server.requests, isEmpty);
  });

  test('late history response after pause is dropped', () async {
    final completer = Completer<Object?>();
    server.handler = (b) => completer.future;
    feed.add(const WalletFeedAttached());
    await Future<void>.delayed(const Duration(milliseconds: 10));
    feed.add(const WalletFeedPaused());
    await Future<void>.delayed(const Duration(milliseconds: 10));
    completer.complete(range(1, 50).reversed.toList());
    await settle();
    expect(feed.state.fills, isEmpty);
    expect(feed.state.historyStatus, HistoryStatus.notLoaded);
  });

  test('older history pages backwards with userFillsByTime', () async {
    // Latest page is full (2000), so older history exists.
    server.handler = (b) {
      if (b['type'] == 'userFills') {
        return range(10001, 12000).reversed.toList();
      }
      final start = b['startTime'] as int;
      final end = b['endTime'] as int;
      final from = start < 5001 ? 5001 : start; // API keeps fills >= 5001
      final all = from > end ? <Map<String, Object?>>[] : range(from, end);
      return all.take(kFillsPageLimit).toList();
    };
    feed.add(const WalletFeedAttached());
    await settle();
    expect(feed.state.reachedStart, isFalse);
    expect(feed.state.fills.length, 2000);

    feed.add(const WalletFeedOlderRequested());
    await settle();
    expect(feed.state.fills.last.time, lessThan(10001));
    // Contiguous: no missing times between the newest and oldest loaded.
    final times = feed.state.fills.map((f) => f.time).toList();
    expect(times.first - times.last + 1, times.length);

    for (var i = 0; i < 10 && !feed.state.reachedStart; i++) {
      feed.add(const WalletFeedOlderRequested());
      await settle();
    }
    expect(feed.state.reachedStart, isTrue);
    expect(feed.state.fills.last.time, 5001);
    expect(feed.state.fills.length, 7000);
  });

  test('idle retention is bounded after the viewer leaves', () async {
    server.handler = (b) => range(1, 2000).reversed.toList();
    feed.add(const WalletFeedAttached());
    await settle();
    snapshot(1971, 2000, 1);
    feed.add(WalletFeedLiveReceived(parsed(range(2001, 2500)), 1));
    await settle();
    expect(feed.state.fills.length, 2500);
    feed.add(const WalletFeedDetached());
    await settle();
    expect(feed.state.fills.length, kIdleRetention);
    expect(feed.state.fills.first.time, 2500);
  });

  test('a burst of live fills is coalesced into few emissions', () async {
    snapshot(1, 10, 1);
    await settle();
    final emitted = <WalletFeedState>[];
    final sub = feed.stream.listen(emitted.add);
    for (var t = 11; t <= 60; t++) {
      feed.add(WalletFeedLiveReceived(parsed([rawFill(time: t, tid: t)]), 1));
    }
    await settle();
    await sub.cancel();
    expect(feed.state.fills.length, 60);
    expect(emitted.length, lessThanOrEqualTo(2));
  });
}
