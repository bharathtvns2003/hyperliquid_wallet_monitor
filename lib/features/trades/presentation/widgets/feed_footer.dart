import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'package:wallet_monitor/core/config/core_text.dart';
import 'package:wallet_monitor/core/theme/hl_colors.dart';
import 'package:wallet_monitor/features/trades/presentation/bloc/wallet_feed/wallet_feed_bloc.dart';
import 'package:wallet_monitor/features/trades/presentation/trades_text.dart';
import 'package:wallet_monitor/features/trades/presentation/widgets/fill_row.dart';

// End of the list: load older, a spinner, or "start of history".
class FeedFooter extends StatelessWidget {
  const FeedFooter({super.key, required this.feed});
  final FeedSnapshot feed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme.bodySmall;
    final text = context.tradesText;
    final core = context.coreText;
    if (feed.historyStatus != HistoryStatus.loaded) {
      return const SizedBox(height: kFillRowExtent);
    }
    if (feed.loadingOlder) {
      return const Center(
        child: SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    }
    if (feed.reachedStart) {
      // With no fills, the list's empty message already says it all.
      if (feed.fills.isEmpty) return const SizedBox.shrink();
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            text.list.startOfHistory(n: feed.fills.length),
            style: theme,
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    if (feed.atCapacity) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            text.list.atCapacity(n: feed.fills.length),
            style: theme,
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    final error = feed.olderError;
    return Center(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (error != null)
            Flexible(
              child: Text(
                text.gaps.older(error, core.api),
                style: theme?.copyWith(color: HlColors.of(context).red),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          TextButton(
            onPressed: () => context.read<WalletFeedBloc>().add(
              const WalletFeedOlderRequested(),
            ),
            child: Text(
              error != null ? core.common.retry : text.list.loadOlder,
            ),
          ),
        ],
      ),
    );
  }
}
