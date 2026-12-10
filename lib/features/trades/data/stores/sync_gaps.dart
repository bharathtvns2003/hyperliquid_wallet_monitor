import 'package:wallet_monitor/features/trades/domain/entities/gap_reason.dart';
import 'package:wallet_monitor/features/trades/domain/entities/sync_gap.dart';

// Time ranges where fills may be missing.
class SyncGaps {
  final List<SyncGap> _gaps = [];

  bool get isEmpty => _gaps.isEmpty;
  bool get isNotEmpty => _gaps.isNotEmpty;

  // Cut off mid-recovery (pause). Safe to resume automatically on reconnect.
  bool get hasInterrupted =>
      _gaps.any((g) => g.reason == GapReason.interrupted);

  bool get hasRetryable => _gaps.any((g) => g.canRetry);

  List<SyncGap> snapshot() => List.unmodifiable(_gaps);

  void add(SyncGap gap) => _gaps.add(gap);

  void remove(SyncGap gap) => _gaps.remove(gap);

  void replace(SyncGap old, SyncGap replacement) {
    final idx = _gaps.indexOf(old);
    if (idx >= 0) {
      _gaps[idx] = replacement;
    } else {
      _gaps.add(replacement);
    }
  }

  // Gaps that end before `time` are outside what we keep.
  void dropBefore(int time) => _gaps.removeWhere((g) => g.to < time);

  // Recovery was cut off (pause, sign-out). Say so instead of "recovering".
  void markInterrupted() {
    for (var i = 0; i < _gaps.length; i++) {
      final g = _gaps[i];
      if (g.reason == GapReason.recovering) {
        _gaps[i] = SyncGap(g.from, g.to, GapReason.interrupted);
      }
    }
  }

  void clear() => _gaps.clear();
}
