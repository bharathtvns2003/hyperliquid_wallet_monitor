import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../bloc/alerts/alerts_bloc.dart';
import '../bloc/auth/auth_bloc.dart';
import '../bloc/clock/clock_bloc.dart';
import '../bloc/connection/connection_bloc.dart';
import '../bloc/wallet_feed/wallet_feed_bloc.dart';
import '../core/format.dart';
import '../data/fill.dart';

/// Inbox icon with unread count; rebuilds only when the count changes.
class InboxButton extends StatelessWidget {
  const InboxButton({super.key});

  @override
  Widget build(BuildContext context) {
    final unread = context.select((AlertsBloc b) => b.state.unreadCount);
    return IconButton(
      tooltip: unread == 0 ? 'Alerts' : 'Alerts ($unread unread)',
      onPressed: () => context.push('/alerts'),
      icon: Badge(
        isLabelVisible: unread > 0,
        label: Text(unread > 99 ? '99+' : '$unread'),
        child: const Icon(Icons.notifications_outlined),
      ),
    );
  }
}

/// Profile / session actions available on every signed-in screen.
class SessionMenu extends StatelessWidget {
  const SessionMenu({super.key});

  @override
  Widget build(BuildContext context) {
    final name = context.select((AuthBloc b) => b.state.profile?.name);
    return PopupMenuButton<String>(
      tooltip: 'Menu',
      onSelected: (v) {
        final auth = context.read<AuthBloc>();
        switch (v) {
          case 'diag':
            context.push('/diagnostics');
          case 'switch':
            auth.add(
              const AuthSignOutRequested(
                reason: 'Signed out. Choose a profile.',
              ),
            );
          case 'reset':
            auth.add(
              const AuthSignOutRequested(
                reason: 'Your session was reset. Sign in again.',
              ),
            );
        }
      },
      itemBuilder: (context) => [
        PopupMenuItem(
          enabled: false,
          child: Text('Signed in as ${name ?? '-'}'),
        ),
        const PopupMenuItem(value: 'diag', child: Text('Diagnostics')),
        const PopupMenuItem(
          value: 'switch',
          child: Text('Switch profile / sign out'),
        ),
        const PopupMenuItem(
          value: 'reset',
          child: Text('Reset session (simulate expiry)'),
        ),
      ],
    );
  }
}

/// Connection health for one wallet: socket state plus whether this
/// wallet's subscription has delivered its snapshot. Independent of trade
/// recency, so quiet wallets still show as live.
///
/// Expects the wallet's [WalletFeedBloc] above it.
class ConnectionBadge extends StatelessWidget {
  const ConnectionBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final socket = context.watch<ConnectionBloc>().state;
    // Refreshes the "Reconnecting in Ns" countdown.
    context.watch<ClockBloc>();
    final feed = context.select(
      (WalletFeedBloc b) =>
          (b.state.syncStatus, b.state.snapshotSeen, b.state.gaps.isNotEmpty),
    );
    final (label, color) = describe(socket, feed.$1, feed.$2, feed.$3);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.circle, size: 10, color: color),
        const SizedBox(width: 4),
        Text(label, style: Theme.of(context).textTheme.labelSmall),
      ],
    );
  }

  static (String, Color) describe(
    SocketState s,
    SyncStatus sync,
    bool snapshotSeen,
    bool hasGaps,
  ) {
    switch (s.status) {
      case SocketStatus.open:
        if (sync == SyncStatus.recovering) {
          return ('Live · recovering', Colors.orange);
        }
        if (hasGaps) return ('Live · history gap', Colors.orange);
        return snapshotSeen && sync == SyncStatus.live
            ? ('Live', Colors.green)
            : ('Subscribing…', Colors.amber);
      case SocketStatus.connecting:
        return ('Connecting…', Colors.amber);
      case SocketStatus.waitingToRetry:
        final secs = s.nextRetryAt
            ?.difference(DateTime.now())
            .inSeconds
            .clamp(0, 999);
        return (
          secs == null ? 'Reconnecting…' : 'Reconnecting in ${secs}s',
          Colors.red,
        );
      case SocketStatus.offline:
        return ('Offline', Colors.red);
      case SocketStatus.paused:
        return ('Paused', Colors.grey);
    }
  }
}

/// Socket-level status shown at the top of signed-in screens.
class SocketBanner extends StatelessWidget {
  const SocketBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<ConnectionBloc>().state;
    switch (s.status) {
      case SocketStatus.open:
      case SocketStatus.paused:
        return const SizedBox.shrink();
      case SocketStatus.connecting:
        return const InfoBanner(
          text: 'Connecting to Hyperliquid…',
          icon: Icons.sync,
        );
      case SocketStatus.waitingToRetry:
        return InfoBanner(
          text:
              'Disconnected (${s.lastError ?? 'connection lost'}). '
              'Reconnecting automatically; missed fills will be recovered.',
          icon: Icons.cloud_off,
          color: Colors.red,
        );
      case SocketStatus.offline:
        return const InfoBanner(
          text:
              'No network connection. Live updates resume when you are '
              'back online.',
          icon: Icons.wifi_off,
          color: Colors.red,
        );
    }
  }
}

/// Rebuilds a relative time label on the shared clock tick.
class RelativeTime extends StatelessWidget {
  const RelativeTime(this.ms, {super.key, this.prefix = '', this.style});
  final int ms;
  final String prefix;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final now = context.watch<ClockBloc>().state.now;
    return Text(
      '$prefix${formatRelative(ms, now: now)}',
      style: style,
      maxLines: 1,
    );
  }
}

class SideChip extends StatelessWidget {
  const SideChip(this.side, {super.key});
  final FillSide side;

  @override
  Widget build(BuildContext context) {
    final buy = side == FillSide.buy;
    return Container(
      width: 40,
      padding: const EdgeInsets.symmetric(vertical: 2),
      decoration: BoxDecoration(
        color: (buy ? Colors.green : Colors.red).withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(4),
      ),
      alignment: Alignment.center,
      child: Text(
        buy ? 'BUY' : 'SELL',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: buy ? Colors.green.shade800 : Colors.red.shade800,
        ),
      ),
    );
  }
}

const double kFillRowExtent = 60;

/// One trade row. Fixed height so the list can use itemExtent.
class FillRow extends StatelessWidget {
  const FillRow(this.fill, {super.key});
  final Fill fill;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final muted = theme.bodySmall?.copyWith(color: Colors.grey.shade700);
    return SizedBox(
      height: kFillRowExtent,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            SideChip(fill.side),
            const SizedBox(width: 12),
            Expanded(
              flex: 3,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    safeText(fill.coin),
                    style: theme.titleSmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(formatFillTime(fill.time), style: muted, maxLines: 1),
                ],
              ),
            ),
            Expanded(
              flex: 4,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    formatUsd(fill.notional),
                    style: theme.titleSmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    '${safeText(fill.sz)} @ ${safeText(fill.px)}',
                    style: muted,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Banner with an optional action, used for errors and sync gaps.
class InfoBanner extends StatelessWidget {
  const InfoBanner({
    super.key,
    required this.text,
    this.icon = Icons.info_outline,
    this.color,
    this.actionLabel,
    this.onAction,
  });

  final String text;
  final IconData icon;
  final Color? color;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final c = color ?? Colors.orange;
    return Container(
      width: double.infinity,
      color: c.withValues(alpha: 0.12),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Icon(icon, size: 18, color: c),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text, style: Theme.of(context).textTheme.bodySmall),
          ),
          if (actionLabel != null)
            TextButton(onPressed: onAction, child: Text(actionLabel!)),
        ],
      ),
    );
  }
}
