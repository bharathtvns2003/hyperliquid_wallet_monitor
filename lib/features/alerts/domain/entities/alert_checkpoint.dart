import 'package:wallet_monitor/core/hyperliquid/entities/fill.dart';

// Newest fill time we've seen, plus the keys that shared that millisecond.
// A fill is new if it's later, or the same time with a key we don't have.
class AlertCheckpoint {
  AlertCheckpoint(this.time, Set<String> keys) : keys = Set.of(keys);

  int time;
  final Set<String> keys;

  bool isProcessed(Fill f) =>
      f.time < time || (f.time == time && keys.contains(f.key));

  bool advance(Fill f) {
    if (f.time > time) {
      time = f.time;
      keys
        ..clear()
        ..add(f.key);
      return true;
    }
    if (f.time == time) return keys.add(f.key);
    return false;
  }
}
