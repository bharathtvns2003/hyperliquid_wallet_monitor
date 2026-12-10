import 'dart:async';

import 'package:wallet_monitor/core/network/api_log_entry.dart';

/// Ring buffer of HTTP calls for the debug overlay. Debug builds only write.
class ApiLogStore {
  ApiLogStore({this.capacity = 100});

  static final ApiLogStore instance = ApiLogStore();

  final int capacity;
  final _entries = <ApiLogEntry>[];
  final _controller = StreamController<List<ApiLogEntry>>.broadcast();
  var _nextId = 1;

  List<ApiLogEntry> get entries => List.unmodifiable(_entries);

  Stream<List<ApiLogEntry>> get stream => _controller.stream;

  int begin({
    required String method,
    required String url,
    required Map<String, String> requestHeaders,
    String? requestBody,
  }) {
    final id = _nextId++;
    _push(
      ApiLogEntry(
        id: id,
        method: method,
        url: url,
        startedAt: DateTime.now(),
        requestHeaders: Map.unmodifiable(requestHeaders),
        requestBody: requestBody,
      ),
    );
    return id;
  }

  void complete(
    int id, {
    int? statusCode,
    Map<String, String>? responseHeaders,
    String? responseBody,
    String? error,
    required int durationMs,
  }) {
    final i = _entries.indexWhere((e) => e.id == id);
    if (i < 0) return;
    _entries[i] = _entries[i].copyWith(
      statusCode: statusCode,
      responseHeaders: responseHeaders == null
          ? null
          : Map.unmodifiable(responseHeaders),
      responseBody: responseBody,
      error: error,
      durationMs: durationMs,
      pending: false,
    );
    _emit();
  }

  void clear() {
    if (_entries.isEmpty) return;
    _entries.clear();
    _emit();
  }

  void _push(ApiLogEntry entry) {
    _entries.insert(0, entry);
    while (_entries.length > capacity) {
      _entries.removeLast();
    }
    _emit();
  }

  void _emit() {
    if (!_controller.hasListener) return;
    _controller.add(entries);
  }

  void dispose() {
    _controller.close();
  }
}
