import 'package:flutter_test/flutter_test.dart';

import 'package:wallet_monitor/core/hyperliquid/entities/socket_error.dart';
import 'package:wallet_monitor/core/hyperliquid/entities/socket_status.dart';
import 'package:wallet_monitor/core/theme/hl_colors.dart';
import 'package:wallet_monitor/features/connection/presentation/widgets/connection_badge.dart';
import 'package:wallet_monitor/features/trades/domain/entities/sync_status.dart';

import '../../../../widget_helpers.dart';

void main() {
  final text = testTexts.connection.badge;
  const colors = HlColors.dark;

  String label({
    SocketStatus status = SocketStatus.open,
    SocketError? socketError,
    SyncStatus sync = SyncStatus.live,
    bool snapshotSeen = true,
  }) => ConnectionBadge.describe(
    text: text,
    status: status,
    nextRetryAt: null,
    socketError: socketError,
    sync: sync,
    snapshotSeen: snapshotSeen,
    hasGaps: false,
    colors: colors,
  ).$1;

  test(
    'a quiet wallet with a snapshot is live, however old its last trade',
    () {
      expect(label(), text.live);
    },
  );

  test('waiting for the snapshot reads as subscribing', () {
    expect(
      label(sync: SyncStatus.waiting, snapshotSeen: false),
      text.subscribing,
    );
  });

  test('a server error before the snapshot reads as not subscribed', () {
    expect(
      label(
        sync: SyncStatus.waiting,
        snapshotSeen: false,
        socketError: SocketError.serverError,
      ),
      text.subscriptionFailed,
    );
  });

  test('a server error does not mark a live wallet as failed', () {
    expect(label(socketError: SocketError.serverError), text.live);
  });
}
