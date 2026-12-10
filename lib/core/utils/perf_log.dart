import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';

import 'package:wallet_monitor/core/utils/perf_entry.dart';

// diagnostics screen, console, and the DevTools timeline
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
