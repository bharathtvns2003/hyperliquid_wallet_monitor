import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'package:wallet_monitor/features/trades/domain/entities/history_status.dart';
import 'package:wallet_monitor/features/trades/presentation/bloc/trade_feed/trade_feed_bloc.dart';
import 'package:wallet_monitor/features/trades/presentation/trades_text.dart';
import 'package:wallet_monitor/features/trades/presentation/widgets/feed_footer.dart';
import 'package:wallet_monitor/features/trades/presentation/widgets/fill_row.dart';

// The filtered fills, plus the "N new trades" pill while the user is
// scrolled away from the top.
class TradeList extends StatelessWidget {
  const TradeList({
    super.key,
    required this.state,
    required this.controller,
    required this.onJumpToTop,
  });

  final TradeFeedState state;
  final ScrollController controller;
  final VoidCallback onJumpToTop;

  @override
  Widget build(BuildContext context) {
    final s = state;
    final feed = s.feed;
    if (s.filtered.isEmpty) {
      if (feed.fills.isEmpty &&
          (feed.historyStatus == HistoryStatus.loading ||
              !feed.hasLoadedSomething)) {
        return const Center(child: CircularProgressIndicator());
      }
      final msg = feed.fills.isNotEmpty
          ? context.tradesText.list.noMatches
          : context.tradesText.list.noFills;
      return ListView(
        children: [
          Padding(
            padding: const EdgeInsets.all(32),
            child: Text(msg, textAlign: TextAlign.center),
          ),
          FeedFooter(feed: feed),
        ],
      );
    }

    final visible = s.visibleCount;
    return Stack(
      children: [
        Scrollbar(
          controller: controller,
          child: CustomScrollView(
            controller: controller,
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
              SliverPadding(
                padding: EdgeInsets.only(
                  top: 4,
                  bottom: MediaQuery.paddingOf(context).bottom + 8,
                ),
                sliver: SliverMainAxisGroup(
                  slivers: [
                    SliverFixedExtentList(
                      itemExtent: kFillRowExtent,
                      delegate: SliverChildBuilderDelegate((context, i) {
                        final fill = s.visibleAt(i);
                        return FillRow(fill, key: ValueKey(fill.key));
                      }, childCount: visible),
                    ),
                    SliverToBoxAdapter(child: FeedFooter(feed: feed)),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (s.pending > 0)
          Positioned(
            top: 8,
            left: 0,
            right: 0,
            child: Center(
              child: FilledButton.icon(
                onPressed: () {
                  context.read<TradeFeedBloc>().add(
                    const TradeFeedLatestShown(),
                  );
                  onJumpToTop();
                },
                icon: const Icon(Icons.arrow_upward, size: 16),
                label: Text(context.tradesText.list.newTrades(n: s.pending)),
              ),
            ),
          ),
      ],
    );
  }
}
