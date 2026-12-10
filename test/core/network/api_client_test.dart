import 'package:flutter_test/flutter_test.dart';

import 'package:wallet_monitor/core/hyperliquid/errors/api_error.dart';
import 'package:wallet_monitor/core/hyperliquid/errors/api_exception.dart';

import '../../helpers.dart';

void main() {
  test('a response over the size cap is rejected before parsing', () async {
    final client = fakeApiClient((_) => 'x' * 64, maxPayloadBytes: 16);
    await expectLater(
      client.postJson('https://example.test/info', data: const {}),
      throwsA(
        isA<ApiException>().having((e) => e.error, 'error', ApiError.malformed),
      ),
    );
  });
}
