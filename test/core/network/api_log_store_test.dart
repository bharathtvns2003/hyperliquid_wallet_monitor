import 'package:flutter_test/flutter_test.dart';

import 'package:wallet_monitor/core/network/api_log_store.dart';

void main() {
  test('begin and complete update the newest entry', () {
    final store = ApiLogStore(capacity: 3);
    final id = store.begin(
      method: 'POST',
      url: 'https://example.com/info',
      requestHeaders: const {'Content-Type': 'application/json'},
      requestBody: '{"type":"userFills"}',
    );
    expect(store.entries, hasLength(1));
    expect(store.entries.single.pending, isTrue);

    store.complete(
      id,
      statusCode: 200,
      responseHeaders: const {'content-type': 'application/json'},
      responseBody: '[]',
      durationMs: 42,
    );
    expect(store.entries.single.pending, isFalse);
    expect(store.entries.single.statusCode, 200);
    expect(store.entries.single.durationMs, 42);
  });

  test('capacity drops the oldest entries', () {
    final store = ApiLogStore(capacity: 2);
    store.begin(
      method: 'POST',
      url: 'a',
      requestHeaders: const {},
    );
    store.begin(
      method: 'POST',
      url: 'b',
      requestHeaders: const {},
    );
    store.begin(
      method: 'POST',
      url: 'c',
      requestHeaders: const {},
    );
    expect(store.entries.map((e) => e.url), ['c', 'b']);
  });

  test('clear empties the buffer', () {
    final store = ApiLogStore();
    store.begin(method: 'POST', url: 'a', requestHeaders: const {});
    store.clear();
    expect(store.entries, isEmpty);
  });
}
