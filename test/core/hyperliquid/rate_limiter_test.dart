import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:wallet_monitor/core/hyperliquid/rate_limiter.dart';

void main() {
  final start = DateTime(2026);

  RateLimiter limiter(FakeAsync fa) =>
      RateLimiter(budgetPerMinute: 100, clock: () => start.add(fa.elapsed));

  test('spent weight drops out after a minute', () {
    fakeAsync((fa) {
      final l = limiter(fa);
      l.acquire(60);
      l.addWeight(20);
      fa.flushMicrotasks();
      expect(l.usedLastMinute, 80);
      fa.elapse(const Duration(seconds: 61));
      expect(l.usedLastMinute, 0);
    });
  });

  test('waits when a request would exceed the budget', () {
    fakeAsync((fa) {
      final l = limiter(fa);
      l.acquire(80);
      var done = false;
      l.acquire(30).then((_) => done = true);
      fa.flushMicrotasks();
      expect(done, isFalse);
      fa.elapse(const Duration(seconds: 59));
      expect(done, isFalse);
      fa.elapse(const Duration(seconds: 2));
      expect(done, isTrue);
    });
  });

  test('a single oversized request still goes through when idle', () {
    fakeAsync((fa) {
      var done = false;
      limiter(fa).acquire(500).then((_) => done = true);
      fa.flushMicrotasks();
      expect(done, isTrue);
    });
  });

  test('cooldown holds every request until it expires', () {
    fakeAsync((fa) {
      final l = limiter(fa)..cooldown(const Duration(seconds: 5));
      var done = false;
      l.acquire(1).then((_) => done = true);
      fa.elapse(const Duration(seconds: 4));
      expect(done, isFalse);
      fa.elapse(const Duration(seconds: 2));
      expect(done, isTrue);
    });
  });
}
