import 'dart:async';
import 'dart:collection';

// Hyperliquid is 1200 weight/min per IP. We stay under that and back off on 429.
class RateLimiter {
  RateLimiter({this.budgetPerMinute = 800, DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final int budgetPerMinute;
  final DateTime Function() _clock;
  final Queue<({DateTime at, int weight})> _spent = Queue();
  DateTime? _cooldownUntil;
  DateTime? _waitingUntil;

  // When a held-back request can go, or null if nothing is waiting.
  DateTime? get waitingUntil {
    final until = _waitingUntil;
    return until != null && until.isAfter(_clock()) ? until : null;
  }

  int get usedLastMinute {
    _prune();
    return _spent.fold(0, (sum, e) => sum + e.weight);
  }

  void _prune() {
    final cutoff = _clock().subtract(const Duration(minutes: 1));
    // Inclusive: otherwise acquire() computes a zero wait and spins.
    while (_spent.isNotEmpty && !_spent.first.at.isAfter(cutoff)) {
      _spent.removeFirst();
    }
  }

  Future<void> acquire(int weight) async {
    while (true) {
      final now = _clock();
      final cooldown = _cooldownUntil;
      if (cooldown != null && cooldown.isAfter(now)) {
        _waitingUntil = cooldown;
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
      _waitingUntil = now.add(wait);
      await Future<void>.delayed(
        wait.isNegative ? const Duration(milliseconds: 50) : wait,
      );
    }
  }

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
