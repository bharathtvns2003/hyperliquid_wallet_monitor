import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'package:wallet_monitor/core/clock/clock_bloc.dart';
import 'package:wallet_monitor/core/hyperliquid/entities/socket_error.dart';
import 'package:wallet_monitor/core/theme/hl_colors.dart';
import 'package:wallet_monitor/features/connection/presentation/bloc/connection_bloc.dart';
import 'package:wallet_monitor/features/connection/presentation/connection_text.dart';
import 'package:wallet_monitor/features/trades/presentation/bloc/wallet_feed/wallet_feed_bloc.dart';

class ConnectionBadge extends StatelessWidget {
  const ConnectionBadge({super.key});

  @override
  Widget build(BuildContext context) {
    // Ignore lastMessageAt / pongs — they change constantly and do not
    // affect the badge label.
    final socket = context.select(
      (ConnectionBloc b) => (
        b.state.socket.status,
        b.state.socket.nextRetryAt,
        b.state.socket.lastError,
      ),
    );
    final feed = context.select(
      (WalletFeedBloc b) => (
        b.state.feed.syncStatus,
        b.state.feed.snapshotSeen,
        b.state.feed.gaps.isNotEmpty,
      ),
    );
    final status = socket.$1;
    final nextRetryAt = socket.$2;
    final colors = HlColors.of(context);
    final text = context.connectionText.badge;
    Widget badge() => _Badge(
      labelColor: describe(
        text: text,
        status: status,
        nextRetryAt: nextRetryAt,
        socketError: socket.$3,
        sync: feed.$1,
        snapshotSeen: feed.$2,
        hasGaps: feed.$3,
        colors: colors,
      ),
    );
    // Countdown text only needs the clock while reconnecting.
    if (status == SocketStatus.waitingToRetry) {
      return BlocBuilder<ClockBloc, ClockState>(builder: (_, _) => badge());
    }
    return badge();
  }

  static (String, Color) describe({
    required ConnectionBadgeText text,
    required SocketStatus status,
    required DateTime? nextRetryAt,
    SocketError? socketError,
    required SyncStatus sync,
    required bool snapshotSeen,
    required bool hasGaps,
    required HlColors colors,
  }) {
    switch (status) {
      case SocketStatus.open:
        if (sync == SyncStatus.recovering) {
          return (text.liveRecovering, colors.yellow);
        }
        if (hasGaps) return (text.liveGap, colors.yellow);
        if (snapshotSeen && sync == SyncStatus.live) {
          return (text.live, colors.green);
        }
        // The server answered with an error and this wallet has no snapshot
        // on this connection: its subscription was refused, not slow.
        if (socketError == SocketError.serverError) {
          return (text.subscriptionFailed, colors.red);
        }
        return (text.subscribing, colors.yellow);
      case SocketStatus.connecting:
        return (text.connecting, colors.yellow);
      case SocketStatus.waitingToRetry:
        final secs = nextRetryAt
            ?.difference(DateTime.now())
            .inSeconds
            .clamp(0, 999);
        return (
          secs == null ? text.reconnecting : text.reconnectingIn(secs: secs),
          colors.red,
        );
      case SocketStatus.offline:
        return (text.offline, colors.red);
      case SocketStatus.paused:
        return (text.paused, colors.textDisabled);
    }
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.labelColor});
  final (String, Color) labelColor;

  @override
  Widget build(BuildContext context) {
    final (label, color) = labelColor;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.circle, size: 10, color: color),
        const SizedBox(width: 4),
        Text(label, style: Theme.of(context).textTheme.labelSmall),
      ],
    );
  }
}
