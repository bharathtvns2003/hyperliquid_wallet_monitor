import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'package:wallet_monitor/core/clock/clock_bloc.dart';
import 'package:wallet_monitor/core/config/core_text.dart';
import 'package:wallet_monitor/core/hyperliquid/rate_limiter.dart';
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
        final busy =
            recovering ||
            feed.refreshing ||
            feed.historyStatus == HistoryStatus.loading;
        if (busy && context.read<RateLimiter?>() != null) {
          children.add(const _RateLimitNotice());
        }
        for (final g in feed.gaps) {
          final retry = !recovering && g.canRetry;
          children.add(
            InfoBanner(
              text: text.list.gap(
                from: formatFillTime(g.from),
                to: formatFillTime(g.to),
                reason: text.gaps.of(g, core.api),
              ),
              icon: Icons.warning_amber,
              actionLabel: retry ? core.common.retry : null,
              onAction: retry
                  ? () => bloc.add(const WalletFeedGapRetryRequested())
                  : null,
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

// A request held back by the limiter looks like a hang without this.
class _RateLimitNotice extends StatelessWidget {
  const _RateLimitNotice();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ClockBloc, ClockState>(
      builder: (context, _) {
        final until = context.read<RateLimiter?>()?.waitingUntil;
        if (until == null) return const SizedBox.shrink();
        final secs = until.difference(DateTime.now()).inSeconds + 1;
        return InfoBanner(
          text: context.tradesText.list.rateLimited(secs: secs),
          icon: Icons.hourglass_empty,
        );
      },
    );
  }
}
