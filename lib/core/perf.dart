import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';

class PerfEntry {
  PerfEntry(this.label, this.detail, this.at);
  final String label;
  final String detail;
  final DateTime at;
}

/// In-memory log of timing measurements, shown on the diagnostics screen and
/// mirrored to the console and DevTools timeline.
class PerfLog {
  static final List<PerfEntry> entries = [];

  static void record(String label, String detail) {
    entries.insert(0, PerfEntry(label, detail, DateTime.now()));
    if (entries.length > 50) entries.removeLast();
    developer.Timeline.instantSync(
      'perf:$label',
      arguments: {'detail': detail},
    );
    debugPrint('[perf] $label: $detail');
  }
}
