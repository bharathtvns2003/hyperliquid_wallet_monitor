import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:wallet_monitor/core/clock/clock_bloc.dart';
import 'package:wallet_monitor/core/config/entities/wallet_info.dart';
import 'package:wallet_monitor/core/hyperliquid/hyperliquid_socket.dart';
import 'package:wallet_monitor/core/hyperliquid/models/parsed_fills.dart';
import 'package:wallet_monitor/features/connection/presentation/bloc/connection_bloc.dart';
import 'package:wallet_monitor/features/trades/data/repositories/wallet_feed_repository.dart';
import 'package:wallet_monitor/features/trades/presentation/bloc/wallet_feed/wallet_feed_bloc.dart';
import 'package:wallet_monitor/features/watchlist/presentation/widgets/wallet_tile.dart';

import '../../../../helpers.dart';
import '../../../../widget_helpers.dart';

void main() {
  late WalletFeedRepository repo;
  late WalletFeedBloc feed;
  late HyperliquidSocket socket;
  late ConnectionBloc connection;
  late ClockBloc clock;

  setUp(() {
    // History fails, so only what the tests push through onSnapshot shows.
    repo = WalletFeedRepository(
      wallet: const WalletInfo(label: 'Whale', address: '0xabc'),
      remote: failingFillsRemote(),
    );
    feed = WalletFeedBloc(repo);
    socket = HyperliquidSocket(users: const []);
    connection = ConnectionBloc(socket);
    clock = ClockBloc();
  });

  tearDown(() async {
    await feed.close();
    await connection.close();
    await clock.close();
    socket.dispose();
    repo.dispose();
  });

  Future<void> pump(WidgetTester tester) => tester.pumpWidget(
    withTexts(
      MultiBlocProvider(
        providers: [
          BlocProvider.value(value: feed),
          BlocProvider.value(value: connection),
          BlocProvider.value(value: clock),
        ],
        child: const WalletTile(),
      ),
    ),
  );

  // Feed updates arrive on a real stream, so let real time pass, then rebuild.
  Future<void> settle(WidgetTester tester) async {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump();
  }

  testWidgets('shows waiting before anything loads', (tester) async {
    await pump(tester);
    expect(find.text('Whale'), findsOneWidget);
    expect(find.text(testTexts.watchlist.tile.waiting), findsOneWidget);
  });

  testWidgets('shows the empty message after an empty snapshot', (
    tester,
  ) async {
    await pump(tester);
    repo.onSnapshot(ParsedFills.parse(const []), 1);
    await settle(tester);
    expect(find.text(testTexts.watchlist.tile.noPerpFills), findsOneWidget);
  });

  testWidgets('shows the latest trade', (tester) async {
    await pump(tester);
    repo.onSnapshot(
      ParsedFills.parse([
        rawFill(time: 1, tid: 1, coin: 'ETH'),
        rawFill(time: 2, tid: 2, coin: 'BTC', sz: '0.5', px: '64000'),
      ]),
      1,
    );
    await settle(tester);
    expect(find.textContaining('BTC 0.5 @ 64000'), findsOneWidget);
    expect(find.textContaining('ETH'), findsNothing);
  });
}
