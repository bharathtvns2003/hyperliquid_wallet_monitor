import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'package:wallet_monitor/core/config/core_text.dart';
import 'package:wallet_monitor/core/theme/hl_colors.dart';
import 'package:wallet_monitor/core/utils/format.dart';
import 'package:wallet_monitor/core/widgets/info_banner.dart';
import 'package:wallet_monitor/features/trades/presentation/bloc/wallet_feed/wallet_feed_bloc.dart';
import 'package:wallet_monitor/features/trades/presentation/trades_text.dart';

// History errors, refresh failures, sync gaps and skipped records, each
// with a retry when one makes sense.
class FeedStatusBanners extends StatelessWidget {
  const FeedStatusBanners({super.key});

  // Only the fields the banners show. New fills alone don't rebuild them.
  static bool _bannersChanged(WalletFeedState a, WalletFeedState b) =>
      a.feed.historyStatus != b.feed.historyStatus ||
      a.feed.historyError != b.feed.historyError ||
      a.feed.refreshing != b.feed.refreshing ||
      a.feed.refreshError != b.feed.refreshError ||
      a.feed.gaps != b.feed.gaps ||
      a.feed.syncStatus != b.feed.syncStatus ||
      a.feed.malformedCount != b.feed.malformedCount;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<WalletFeedBloc, WalletFeedState>(
      buildWhen: _bannersChanged,
      builder: (context, state) {
        final feed = state.feed;
        final bloc = context.read<WalletFeedBloc>();
        final text = context.tradesText;
        final core = context.coreText;
        final children = <Widget>[];
        if (feed.historyStatus == HistoryStatus.loading || feed.refreshing) {
          children.add(const LinearProgressIndicator(minHeight: 2));
        }
        switch (feed.historyStatus) {
          case HistoryStatus.error:
            children.add(
              InfoBanner(
                text: text.list.historyFailed(
                  error: core.api.of(feed.historyError!),
                ),
                icon: Icons.error_outline,
                color: HlColors.of(context).red,
                actionLabel: core.common.retry,
                onAction: () => bloc.add(const WalletFeedHistoryRetried()),
              ),
            );
          case HistoryStatus.loading:
          case HistoryStatus.notLoaded:
          case HistoryStatus.loaded:
            break;
        }
        if (feed.refreshError != null) {
          children.add(
            InfoBanner(
              text: text.list.refreshFailed(
                error: core.api.of(feed.refreshError!),
              ),
              icon: Icons.error_outline,
              color: HlColors.of(context).red,
              actionLabel: core.common.retry,
              onAction: () => bloc.add(const WalletFeedRefreshRequested()),
            ),
          );
        }
        final recovering = feed.syncStatus == SyncStatus.recovering;
        for (final g in feed.gaps) {
          children.add(
            InfoBanner(
              text: text.list.gap(
                from: formatFillTime(g.from),
                to: formatFillTime(g.to),
                reason: text.gaps.of(g, core.api),
              ),
              icon: Icons.warning_amber,
              actionLabel: recovering ? null : core.common.retry,
              onAction: recovering
                  ? null
                  : () => bloc.add(const WalletFeedGapRetryRequested()),
            ),
          );
        }
        if (feed.malformedCount > 0) {
          children.add(
            InfoBanner(text: text.list.malformed(n: feed.malformedCount)),
          );
        }
        return Column(mainAxisSize: MainAxisSize.min, children: children);
      },
    );
  }
}
