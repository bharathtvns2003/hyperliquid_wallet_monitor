import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:wallet_monitor/core/config/entities/wallet_info.dart';
import 'package:wallet_monitor/core/hyperliquid/models/parsed_fills.dart';
import 'package:wallet_monitor/features/trades/data/repositories/wallet_feed_repository.dart';
import 'package:wallet_monitor/features/trades/data/sources/fills_remote.dart';
import 'package:wallet_monitor/features/trades/domain/entities/feed_snapshot.dart';
import 'package:wallet_monitor/features/trades/domain/entities/gap_reason.dart';
import 'package:wallet_monitor/features/trades/domain/entities/history_status.dart';
import 'package:wallet_monitor/features/trades/domain/entities/sync_status.dart';

import '../../../helpers.dart';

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

  FillsRemote remote() => fakeFillsRemote((body) async {
    requests.add(body);
    return handler!(body);
  });
}

/// Longer than the live-fill flush interval so throttled emissions land.
Future<void> settle() =>
    Future<void>.delayed(const Duration(milliseconds: 250));

void main() {
  late FakeServer server;
  late WalletFeedRepository feed;

  setUp(() {
    server = FakeServer();
    feed = WalletFeedRepository(wallet: wallet, remote: server.remote());
  });

  tearDown(() => feed.dispose());

  void snapshot(int from, int to, int conn) =>
      feed.onSnapshot(parsed(range(from, to)), conn);

  test('history and snapshot overlap merges without duplicates', () async {
    server.handler = (b) => range(1, 100).reversed.toList();
    snapshot(71, 100, 1);
    feed.attach();
    await settle();
    expect(feed.current.historyStatus, HistoryStatus.loaded);
    expect(feed.current.fills.length, 100);
    expect(feed.current.fills.first.time, 100);
    expect(feed.current.fills.map((f) => f.key).toSet().length, 100);
    expect(feed.current.gaps, isEmpty);

    // Live fill plus a duplicate of an existing one.
    feed.onLive(
      parsed([rawFill(time: 101, tid: 101), rawFill(time: 100, tid: 100)]),
      1,
    );
    await settle();
    expect(feed.current.fills.length, 101);
    expect(feed.current.fills.first.time, 101);
  });

  test('live messages from a previous connection are ignored', () async {
    snapshot(1, 10, 1);
    feed.socketDown();
    snapshot(1, 10, 2);
    feed.onLive(parsed([rawFill(time: 11, tid: 11)]), 1);
    await settle();
    expect(feed.current.fills.length, 10);
  });

  test('reconnect gap is recovered from history while viewed', () async {
    server.handler = (b) => range(1, 100).reversed.toList();
    feed.attach();
    await settle();
    snapshot(71, 100, 1);
    feed.socketDown();
    await settle();

    // 200 fills happened while disconnected; the new snapshot starts at 271.
    server.handler = (b) => range(101, 300).reversed.toList();
    snapshot(271, 300, 2);
    await settle();
    expect(feed.current.gaps, isEmpty);
    expect(feed.current.syncStatus, SyncStatus.live);
    expect(feed.current.fills.length, 300);
  });

  test('unrecoverable gap is reported, not hidden', () async {
    server.handler = (b) => range(1, 100).reversed.toList();
    feed.attach();
    await settle();
    snapshot(71, 100, 1);
    feed.socketDown();
    await settle();
    server.handler = (b) => 500;
    snapshot(271, 300, 2);
    await settle();
    expect(feed.current.gaps.length, 1);
    expect(feed.current.gaps.single.from, 100);
    expect(feed.current.gaps.single.to, 271);
    expect(feed.current.gaps.single.reason, GapReason.couldNotRecover);

    // Reconnect snapshot must not auto-retry permanent failures.
    final before = server.requests.length;
    server.handler = (b) => 500;
    snapshot(290, 320, 3);
    await settle();
    expect(server.requests.length, before);
    expect(feed.current.gaps.single.reason, GapReason.couldNotRecover);

    server.handler = (b) => range(100, 271);
    feed.retryGaps();
    await settle();
    expect(feed.current.gaps, isEmpty);
  });

  test('reconnect snapshot resumes interrupted gaps', () async {
    server.handler = (b) => range(1, 100).reversed.toList();
    feed.attach();
    await settle();
    snapshot(71, 100, 1);
    feed.socketDown();
    await settle();

    final blocked = Completer<Object?>();
    server.handler = (b) => blocked.future;
    snapshot(271, 300, 2);
    await Future<void>.delayed(const Duration(milliseconds: 10));
    expect(feed.current.gaps.single.reason, GapReason.recovering);
    feed.pause();
    blocked.complete(500);
    await settle();
    expect(feed.current.gaps.single.reason, GapReason.interrupted);

    server.handler = (b) => range(100, 300).reversed.toList();
    snapshot(271, 300, 3);
    await settle();
    expect(feed.current.gaps, isEmpty);
    expect(feed.current.syncStatus, SyncStatus.live);
  });

  test('not-viewed wallet with a gap re-anchors on the snapshot', () async {
    snapshot(1, 30, 1);
    feed.socketDown();
    snapshot(500, 529, 2);
    await settle();
    expect(feed.current.fills.length, 30);
    expect(feed.current.fills.last.time, 500);
    expect(server.requests, isEmpty);
  });

  test('late history response after pause is dropped', () async {
    final completer = Completer<Object?>();
    server.handler = (b) => completer.future;
    feed.attach();
    await Future<void>.delayed(const Duration(milliseconds: 10));
    feed.pause();
    await Future<void>.delayed(const Duration(milliseconds: 10));
    completer.complete(range(1, 50).reversed.toList());
    await settle();
    expect(feed.current.fills, isEmpty);
    expect(feed.current.historyStatus, HistoryStatus.notLoaded);
  });

  test('resume refetches the latest page only for a viewed wallet', () async {
    server.handler = (b) => range(1, 50).reversed.toList();
    feed.attach();
    await settle();
    feed.pause();
    server.handler = (b) => range(1, 80).reversed.toList();
    await feed.resume();
    await settle();
    expect(feed.current.fills.length, 80);
    expect(feed.current.fills.map((f) => f.key).toSet().length, 80);

    feed.detach();
    final before = server.requests.length;
    feed.pause();
    await feed.resume();
    expect(server.requests.length, before);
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
    feed.attach();
    await settle();
    expect(feed.current.reachedStart, isFalse);
    expect(feed.current.fills.length, 2000);

    feed.loadOlder();
    await settle();
    expect(feed.current.fills.last.time, lessThan(10001));
    // Contiguous: no missing times between the newest and oldest loaded.
    final times = feed.current.fills.map((f) => f.time).toList();
    expect(times.first - times.last + 1, times.length);

    for (var i = 0; i < 10 && !feed.current.reachedStart; i++) {
      feed.loadOlder();
      await settle();
    }
    expect(feed.current.reachedStart, isTrue);
    expect(feed.current.fills.last.time, 5001);
    expect(feed.current.fills.length, 7000);
  });

  test('a dense stretch shrinks the window instead of sticking', () async {
    const end = 2000000;
    server.handler = (b) {
      if (b['type'] == 'userFills') {
        return range(end - 1999, end).reversed.toList();
      }
      final start = b['startTime'] as int;
      final stop = b['endTime'] as int;
      const earliest = end - 15000;
      final from = start < earliest ? earliest : start;
      if (from > stop || from > end) return <Map<String, Object?>>[];
      final to = stop < end ? stop : end;
      return range(from, to).take(kFillsPageLimit).toList();
    };
    feed.attach();
    await settle();
    expect(feed.current.reachedStart, isFalse);

    // Several sequential paged requests: wait for the call, not a fixed delay.
    final before = server.requests.length;
    await feed.loadOlder();
    await settle();
    expect(feed.current.olderError, isNull);
    // One probe measures the density, the resized window lands: not 10
    // requests with 5 thrown-away full pages.
    expect(server.requests.length - before, lessThanOrEqualTo(3));
    expect(feed.current.fills.last.time, lessThan(end - 1999));
    final times = feed.current.fills.map((f) => f.time).toList();
    expect(times.first - times.last + 1, times.length);
  });

  test('a slightly too wide window walks on instead of refetching', () async {
    // One fill every 20ms. The estimated window holds ~3000: one full page,
    // then the walk finishes it. Nothing fetched is thrown away.
    const end = 4000000;
    List<Map<String, Object?>> every20(int from, int to) => [
      for (var t = from + (20 - from % 20) % 20; t <= to; t += 20)
        rawFill(time: t, tid: t),
    ];
    server.handler = (b) {
      if (b['type'] == 'userFills') {
        return every20(end - 39980, end).reversed.toList();
      }
      final start = b['startTime'] as int;
      final stop = b['endTime'] as int;
      return every20(start, stop).take(kFillsPageLimit).toList();
    };
    feed.attach();
    await settle();
    final oldest = feed.current.fills.last.time;

    final before = server.requests.length;
    await feed.loadOlder();
    await settle();
    expect(feed.current.olderError, isNull);
    expect(server.requests.length - before, 2);
    expect(feed.current.fills.last.time, lessThan(oldest - 39980));
    final times = feed.current.fills.map((f) => f.time).toList();
    expect((times.first - times.last) ~/ 20 + 1, times.length);
  });

  test('idle retention is bounded after the viewer leaves', () async {
    server.handler = (b) => range(1, 2000).reversed.toList();
    feed.attach();
    await settle();
    snapshot(1971, 2000, 1);
    feed.onLive(parsed(range(2001, 2500)), 1);
    await settle();
    expect(feed.current.fills.length, 2500);
    feed.detach();
    await settle();
    expect(feed.current.fills.length, kIdleRetention);
    expect(feed.current.fills.first.time, 2500);
  });

  test('a burst of live fills is coalesced into few emissions', () async {
    snapshot(1, 10, 1);
    await settle();
    final emitted = <FeedSnapshot>[];
    final sub = feed.snapshots.listen(emitted.add);
    for (var t = 11; t <= 60; t++) {
      feed.onLive(parsed([rawFill(time: t, tid: t)]), 1);
    }
    await settle();
    await sub.cancel();
    expect(feed.current.fills.length, 60);
    expect(emitted.length, lessThanOrEqualTo(2));
  });

  test('manual refresh keeps fills when the request fails', () async {
    server.handler = (b) => range(1, 40).reversed.toList();
    feed.attach();
    await settle();
    expect(feed.current.historyStatus, HistoryStatus.loaded);
    expect(feed.current.fills.length, 40);

    server.handler = (b) => 502;
    await feed.refreshHistory();
    await settle();
    expect(feed.current.historyStatus, HistoryStatus.loaded);
    expect(feed.current.fills.length, 40);
    expect(feed.current.refreshing, isFalse);
    expect(feed.current.refreshError, isNotNull);

    server.handler = (b) => range(1, 55).reversed.toList();
    await feed.refreshHistory();
    await settle();
    expect(feed.current.fills.length, 55);
    expect(feed.current.refreshError, isNull);
  });

  test('a failed refresh on resume keeps the loaded feed', () async {
    server.handler = (b) => range(1, 40).reversed.toList();
    feed.attach();
    await settle();
    feed.pause();

    server.handler = (b) => 502;
    await feed.resume();
    await settle();
    expect(feed.current.historyStatus, HistoryStatus.loaded);
    expect(feed.current.fills.length, 40);
    expect(feed.current.refreshError, isNotNull);
  });
}
