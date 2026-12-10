import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:wallet_monitor/features/trades/domain/entities/feed_snapshot.dart';
import 'package:wallet_monitor/features/trades/domain/entities/history_status.dart';
import 'package:wallet_monitor/features/trades/presentation/bloc/trade_feed/trade_feed_bloc.dart';
import 'package:wallet_monitor/features/trades/presentation/widgets/trade_list.dart';

import '../../../../widget_helpers.dart';

void main() {
  late ScrollController scroll;

  setUp(() => scroll = ScrollController());
  tearDown(() => scroll.dispose());

  Future<void> pump(WidgetTester tester, FeedSnapshot feed) =>
      tester.pumpWidget(
        withTexts(
          TradeList(
            state: TradeFeedState(feed: feed),
            controller: scroll,
            onJumpToTop: () {},
          ),
        ),
      );

  final noFills = find.text(testTexts.trades.list.noFills);
  final nothingToShow = find.text(testTexts.trades.list.nothingToShow);
  final spinner = find.byType(CircularProgressIndicator);

  testWidgets('spins while history is loading', (tester) async {
    await pump(
      tester,
      const FeedSnapshot(
        historyStatus: HistoryStatus.loading,
        snapshotSeen: true,
      ),
    );
    expect(spinner, findsOneWidget);
    expect(noFills, findsNothing);
  });

  testWidgets('says there are no fills after an empty history', (tester) async {
    await pump(
      tester,
      const FeedSnapshot(
        historyStatus: HistoryStatus.loaded,
        reachedStart: true,
      ),
    );
    expect(noFills, findsOneWidget);
    expect(spinner, findsNothing);
    expect(find.text(testTexts.trades.list.startOfHistory(n: 0)), findsNothing);
  });

  // A full page of spot-only fills leaves nothing to list, but more behind it.
  testWidgets('keeps Load older when more history exists', (tester) async {
    await pump(tester, const FeedSnapshot(historyStatus: HistoryStatus.loaded));
    expect(noFills, findsOneWidget);
    expect(find.text(testTexts.trades.list.loadOlder), findsOneWidget);
  });

  for (final snapshotSeen in [false, true]) {
    testWidgets('a failed history neither spins nor claims the wallet is '
        'empty (snapshotSeen: $snapshotSeen)', (tester) async {
      await pump(
        tester,
        FeedSnapshot(
          historyStatus: HistoryStatus.error,
          snapshotSeen: snapshotSeen,
        ),
      );
      expect(nothingToShow, findsOneWidget);
      expect(noFills, findsNothing);
      expect(spinner, findsNothing);
    });
  }
}
