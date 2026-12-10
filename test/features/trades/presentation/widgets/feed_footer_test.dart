import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:wallet_monitor/core/config/entities/wallet_info.dart';
import 'package:wallet_monitor/core/hyperliquid/errors/api_error.dart';
import 'package:wallet_monitor/core/hyperliquid/errors/api_exception.dart';
import 'package:wallet_monitor/core/hyperliquid/models/parsed_fills.dart';
import 'package:wallet_monitor/features/trades/data/repositories/wallet_feed_repository.dart';
import 'package:wallet_monitor/features/trades/presentation/bloc/wallet_feed/wallet_feed_bloc.dart';
import 'package:wallet_monitor/features/trades/presentation/widgets/feed_footer.dart';

import '../../../../helpers.dart';
import '../../../../widget_helpers.dart';

void main() {
  late WalletFeedRepository repo;
  late WalletFeedBloc bloc;

  setUp(() {
    repo = WalletFeedRepository(
      wallet: const WalletInfo(label: 'T1', address: '0xabc'),
      remote: emptyFillsRemote(),
    );
    bloc = WalletFeedBloc(repo);
  });

  tearDown(() async {
    await bloc.close();
    repo.dispose();
  });

  Future<void> pump(WidgetTester tester, FeedSnapshot feed) =>
      tester.pumpWidget(
        withTexts(
          BlocProvider.value(
            value: bloc,
            child: FeedFooter(feed: feed),
          ),
        ),
      );

  testWidgets('offers to load older fills', (tester) async {
    await pump(tester, const FeedSnapshot(historyStatus: HistoryStatus.loaded));
    expect(find.text(testTexts.trades.list.loadOlder), findsOneWidget);
  });

  testWidgets('a failed older load shows why and becomes a retry', (
    tester,
  ) async {
    await pump(
      tester,
      const FeedSnapshot(
        historyStatus: HistoryStatus.loaded,
        olderError: OlderFillsError(ApiException(ApiError.rateLimited)),
      ),
    );
    expect(find.text(testTexts.core.api.rateLimited), findsOneWidget);
    expect(find.text(testTexts.core.common.retry), findsOneWidget);
  });

  testWidgets('a range too dense to page has its own message', (tester) async {
    await pump(
      tester,
      const FeedSnapshot(
        historyStatus: HistoryStatus.loaded,
        olderError: OlderFillsError(),
      ),
    );
    expect(find.text(testTexts.trades.gaps.tooManyInRange), findsOneWidget);
  });

  testWidgets('says when the start of history is reached', (tester) async {
    await pump(
      tester,
      FeedSnapshot(
        fills: ParsedFills.parse([rawFill(time: 1, tid: 1)]).inScope,
        historyStatus: HistoryStatus.loaded,
        reachedStart: true,
      ),
    );
    expect(
      find.text(testTexts.trades.list.startOfHistory(n: 1)),
      findsOneWidget,
    );
  });

  testWidgets('stays blank when history is complete and empty', (tester) async {
    await pump(
      tester,
      const FeedSnapshot(
        historyStatus: HistoryStatus.loaded,
        reachedStart: true,
      ),
    );
    expect(find.byType(Text), findsNothing);
  });
}
