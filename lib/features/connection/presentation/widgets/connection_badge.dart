import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'package:wallet_monitor/core/clock/clock_bloc.dart';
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
      (ConnectionBloc b) => (b.state.socket.status, b.state.socket.nextRetryAt),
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
    // Countdown text only needs the clock while reconnecting.
    if (status == SocketStatus.waitingToRetry) {
      return BlocBuilder<ClockBloc, ClockState>(
        builder: (context, _) => _Badge(
          labelColor: describe(
            context.connectionText.badge,
            status,
            nextRetryAt,
            feed.$1,
            feed.$2,
            feed.$3,
            colors,
          ),
        ),
      );
    }
    return _Badge(
      labelColor: describe(
        context.connectionText.badge,
        status,
        nextRetryAt,
        feed.$1,
        feed.$2,
        feed.$3,
        colors,
      ),
    );
  }

  static (String, Color) describe(
    ConnectionBadgeText text,
    SocketStatus status,
    DateTime? nextRetryAt,
    SyncStatus sync,
    bool snapshotSeen,
    bool hasGaps,
    HlColors colors,
  ) {
    switch (status) {
      case SocketStatus.open:
        if (sync == SyncStatus.recovering) {
          return (text.liveRecovering, colors.yellow);
        }
        if (hasGaps) return (text.liveGap, colors.yellow);
        return snapshotSeen && sync == SyncStatus.live
            ? (text.live, colors.green)
            : (text.subscribing, colors.yellow);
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
