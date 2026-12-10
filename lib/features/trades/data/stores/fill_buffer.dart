import 'package:wallet_monitor/core/hyperliquid/entities/fill.dart';

// Newest-first fills with dedupe. New fills queue up and are merged in one
// pass, so a burst costs a single sort and a single new list.
class FillBuffer {
  List<Fill> _fills = const [];
  final Set<String> _keys = {};
  final List<Fill> _incoming = [];
  int _version = 0;

  List<Fill> get fills => _fills;

  // Bumped on every change. Cheaper to compare than the list itself.
  int get version => _version;

  void enqueue(Iterable<Fill> fills) {
    for (final f in fills) {
      if (_keys.add(f.key)) _incoming.add(f);
    }
  }

  // Builds a new list: the old one may still be on screen.
  bool applyIncoming() {
    if (_incoming.isEmpty) return false;
    final batch = List.of(_incoming)..sort();
    _incoming.clear();
    final cur = _fills;
    final merged = List<Fill>.filled(
      cur.length + batch.length,
      batch.first,
      growable: true,
    );
    var i = 0, j = 0, k = 0;
    while (i < cur.length && j < batch.length) {
      merged[k++] = cur[i].compareTo(batch[j]) <= 0 ? cur[i++] : batch[j++];
    }
    while (i < cur.length) {
      merged[k++] = cur[i++];
    }
    while (j < batch.length) {
      merged[k++] = batch[j++];
    }
    _fills = merged;
    _version++;
    return true;
  }

  // Keeps the newest `cap` fills. Returns the oldest kept time, or null if
  // nothing was dropped.
  int? trim(int cap) {
    if (_fills.length <= cap) return null;
    final kept = _fills.sublist(0, cap);
    for (var i = cap; i < _fills.length; i++) {
      _keys.remove(_fills[i].key);
    }
    _fills = kept;
    _version++;
    return kept.last.time;
  }

  void clear() {
    _fills = const [];
    _keys.clear();
    _incoming.clear();
    _version++;
  }
}
