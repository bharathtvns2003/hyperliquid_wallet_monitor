import 'dart:async';
import 'dart:collection';

/// Sliding-window weight budget for Hyperliquid REST requests.
///
/// Hyperliquid allows 1200 weight per minute per IP. We spend at most
/// [budgetPerMinute] so other tabs/devices on the same IP keep headroom, and
/// honour an explicit cooldown after a 429.
class RateLimiter {
  RateLimiter({this.budgetPerMinute = 800, DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final int budgetPerMinute;
  final DateTime Function() _clock;
  final Queue<({DateTime at, int weight})> _spent = Queue();
  DateTime? _cooldownUntil;

  int get usedLastMinute {
    _prune();
    return _spent.fold(0, (sum, e) => sum + e.weight);
  }

  void _prune() {
    final cutoff = _clock().subtract(const Duration(minutes: 1));
    while (_spent.isNotEmpty && _spent.first.at.isBefore(cutoff)) {
      _spent.removeFirst();
    }
  }

  /// Waits until [weight] fits in the budget, then records it.
  Future<void> acquire(int weight) async {
    while (true) {
      final now = _clock();
      final cooldown = _cooldownUntil;
      if (cooldown != null && cooldown.isAfter(now)) {
        await Future<void>.delayed(cooldown.difference(now));
        continue;
      }
      _prune();
      final used = _spent.fold(0, (sum, e) => sum + e.weight);
      if (used + weight <= budgetPerMinute || _spent.isEmpty) {
        _spent.add((at: now, weight: weight));
        return;
      }
      final wait = _spent.first.at
          .add(const Duration(minutes: 1))
          .difference(now);
      await Future<void>.delayed(
        wait.isNegative ? const Duration(milliseconds: 50) : wait,
      );
    }
  }

  /// Records extra weight discovered after the response (per-item cost).
  void addWeight(int weight) {
    if (weight <= 0) return;
    _spent.add((at: _clock(), weight: weight));
  }

  void cooldown(Duration d) {
    final until = _clock().add(d);
    if (_cooldownUntil == null || until.isAfter(_cooldownUntil!)) {
      _cooldownUntil = until;
    }
  }
}
