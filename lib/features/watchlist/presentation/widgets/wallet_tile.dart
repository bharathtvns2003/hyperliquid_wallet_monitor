import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'package:wallet_monitor/core/config/core_text.dart';
import 'package:wallet_monitor/core/routing/app_routes.dart';
import 'package:wallet_monitor/core/routing/navigation.dart';
import 'package:wallet_monitor/core/theme/hl_colors.dart';
import 'package:wallet_monitor/core/utils/address.dart';
import 'package:wallet_monitor/core/utils/format.dart';
import 'package:wallet_monitor/core/widgets/relative_time.dart';
import 'package:wallet_monitor/core/widgets/side_chip.dart';
import 'package:wallet_monitor/features/connection/presentation/widgets/connection_badge.dart';
import 'package:wallet_monitor/features/trades/presentation/bloc/wallet_feed/wallet_feed_bloc.dart';
import 'package:wallet_monitor/features/watchlist/presentation/watchlist_text.dart';

class WalletTile extends StatelessWidget {
  const WalletTile({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final colors = HlColors.of(context);
    final wallet = context.read<WalletFeedBloc>().wallet;
    return InkWell(
      hoverColor: colors.textPrimary.withValues(alpha: 0.04),
      splashColor: colors.accent.withValues(alpha: 0.08),
      onTap: () => Navigation.push(AppRoutes.wallet(wallet.address)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    wallet.label,
                    style: theme.titleMedium,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const ConnectionBadge(),
              ],
            ),
            Text(
              shortenAddress(wallet.address),
              style: theme.bodySmall?.copyWith(
                color: colors.textTertiary,
                fontFamily: 'monospace',
              ),
            ),
            const SizedBox(height: 8),
            // Only the latest trade matters here, so skip rebuilds for
            // fills that don't change it.
            BlocBuilder<WalletFeedBloc, WalletFeedState>(
              buildWhen: (a, b) =>
                  a.feed.latest != b.feed.latest ||
                  a.feed.hasLoadedSomething != b.feed.hasLoadedSomething,
              builder: (context, state) {
                final s = state.feed;
                final latest = s.latest;
                if (latest == null) {
                  return Text(
                    s.hasLoadedSomething
                        ? context.watchlistText.tile.noPerpFills
                        : context.watchlistText.tile.waiting,
                    style: theme.bodySmall,
                  );
                }
                return Row(
                  children: [
                    SideChip(latest.side),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        context.watchlistText.tile.latestTrade(
                          coin: safeText(latest.coin),
                          sz: safeText(latest.sz),
                          px: safeText(latest.px),
                          usd: formatUsd(latest.notional),
                        ),
                        style: theme.bodyMedium?.copyWith(
                          color: colors.textSecondary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    RelativeTime(
                      latest.time,
                      prefix: context.coreText.common.lastTradePrefix,
                      style: theme.bodySmall,
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
