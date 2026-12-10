import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:wallet_monitor/core/routing/app_routes.dart';
import 'package:wallet_monitor/core/routing/navigation.dart';
import 'package:wallet_monitor/features/trades/presentation/bloc/wallet_feed/wallet_feed_bloc.dart';
import 'package:wallet_monitor/features/trades/presentation/models/side_filter.dart';
import 'package:wallet_monitor/features/trades/presentation/widgets/fill_row.dart';
import 'package:wallet_monitor/features/trades/presentation/widgets/wallet_feed_view.dart';

import 'support.dart';

// Frame timings while scrolling a populated trade list, and while filtering
// with the live socket running. Profile build on a real device:
//
//   flutter drive --profile --no-dds -d <device> \
//     --driver=test_driver/perf_driver.dart \
//     --target=integration_test/scroll_perf_test.dart
//
// Writes build/scrolling.json and build/filtering.json.
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  // Real frames at the display's pace, not test-driven ones.
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets('trade list frame timings', (tester) async {
    final texts = await launchClean();
    await pumpUntil(
      tester,
      find.text(texts.auth.signIn.continueAs(name: 'Alice')),
    );
    await tester.tap(find.text(texts.auth.signIn.continueAs(name: 'Alice')));
    await pumpUntil(tester, find.text(texts.watchlist.title));

    Navigation.push(AppRoutes.wallet(trader1));
    await pumpUntil(tester, find.byType(FillRow));
    WalletFeedBloc feed() =>
        tester.element(find.byType(WalletFeedView)).read<WalletFeedBloc>();
    await pumpUntil(
      tester,
      find.byWidgetPredicate(
        (_) => feed().state.feed.historyStatus == HistoryStatus.loaded,
      ),
    );
    await pumpFor(tester, const Duration(seconds: 2));
    final list = find.byType(CustomScrollView);
    final rowsAtStart = feed().state.feed.fills.length;

    // 1. Scrolling: flings down through the history, then back up.
    await binding.watchPerformance(() async {
      for (var i = 0; i < 6; i++) {
        await tester.fling(list, const Offset(0, -1200), 4000);
        await pumpFor(tester, const Duration(milliseconds: 1500));
      }
      for (var i = 0; i < 6; i++) {
        await tester.fling(list, const Offset(0, 1200), 4000);
        await pumpFor(tester, const Duration(milliseconds: 1500));
      }
    }, reportKey: 'scrolling');

    // 2. Filtering and toggling side while the socket keeps delivering.
    final symbol = feed().state.feed.fills.first.symbol;
    final field = find.byType(TextField);
    Finder side(String label) => find.descendant(
      of: find.byType(SegmentedButton<SideFilter>),
      matching: find.text(label),
    );
    await binding.watchPerformance(() async {
      for (var round = 0; round < 3; round++) {
        for (var n = 1; n <= symbol.length; n++) {
          await tester.enterText(field, symbol.substring(0, n));
          await pumpFor(tester, const Duration(milliseconds: 250));
        }
        for (final label in [
          texts.trades.filters.buy,
          texts.trades.filters.sell,
          texts.trades.filters.all,
        ]) {
          await tester.tap(side(label));
          await pumpFor(tester, const Duration(milliseconds: 400));
        }
        await tester.fling(list, const Offset(0, -800), 3000);
        await pumpFor(tester, const Duration(milliseconds: 800));
        await tester.enterText(field, '');
        await pumpFor(tester, const Duration(milliseconds: 400));
      }
    }, reportKey: 'filtering');

    binding.reportData!['context'] = {
      'wallet': trader1,
      'rows_loaded': rowsAtStart,
      'rows_after': feed().state.feed.fills.length,
      'filter_symbol': symbol,
    };
  });
}
