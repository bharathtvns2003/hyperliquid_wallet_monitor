import 'package:flutter_test/flutter_test.dart';

import 'package:wallet_monitor/core/config/entities/wallet_info.dart';
import 'package:wallet_monitor/core/hyperliquid/entities/fill_side.dart';
import 'package:wallet_monitor/core/hyperliquid/models/parsed_fills.dart';
import 'package:wallet_monitor/features/trades/data/repositories/wallet_feed_repository.dart';
import 'package:wallet_monitor/features/trades/presentation/bloc/trade_feed/trade_feed_bloc.dart';

import '../../../helpers.dart';

const addr = '0xf5d81a135f756ca16544e53c20fc20643ec3ad53';

Future<void> settle() async {
  await Future<void>.delayed(const Duration(milliseconds: 250));
  // On a busy machine the timer can fire with a response still part-way
  // through, so let queued events run too.
  await pumpEventQueue();
}

void main() {
  late WalletFeedRepository feed;
  late TradeFeedBloc view;

  setUp(() async {
    // History fails so only the snapshot/live data below is present.
    feed = WalletFeedRepository(
      wallet: const WalletInfo(label: 'T1', address: addr),
      remote: failingFillsRemote(),
    );
    feed.onSnapshot(
      ParsedFills.parse([
        for (var t = 1; t <= 20; t++)
          rawFill(
            time: t,
            tid: t,
            coin: t.isEven ? 'BTC' : 'ETH',
            side: t % 3 == 0 ? 'A' : 'B',
          ),
      ]),
      1,
    );
    view = TradeFeedBloc(feed);
    await settle();
  });

  tearDown(() async {
    await view.close();
    feed.dispose();
  });

  test('filters by symbol (case-insensitive) and side', () async {
    expect(view.state.visibleCount, 20);
    view.add(const TradeFeedSymbolChanged('btc'));
    await settle();
    expect(view.state.symbol, 'BTC');
    expect(view.state.visibleCount, 10);
    expect(view.state.filtered.every((f) => f.coin == 'BTC'), isTrue);

    final seq = view.state.filterSeq;
    view.add(const TradeFeedSideChanged(FillSide.sell));
    await settle();
    expect(view.state.filterSeq, seq + 1);
    expect(
      view.state.filtered.every(
        (f) => f.coin == 'BTC' && f.side == FillSide.sell,
      ),
      isTrue,
    );
  });

  test('a traded symbol matches exactly, anything else as a prefix', () async {
    feed.onLive(
      ParsedFills.parse([rawFill(time: 21, tid: 21, coin: 'ETHFI')]),
      1,
    );
    await settle();
    view.add(const TradeFeedSymbolChanged('eth'));
    await settle();
    expect(view.state.filtered.every((f) => f.coin == 'ETH'), isTrue);
    expect(view.state.visibleCount, 10);

    view.add(const TradeFeedSymbolChanged('et'));
    await settle();
    expect(view.state.visibleCount, 11, reason: 'ETH and ETHFI');

    view.add(const TradeFeedSymbolChanged('bt'));
    await settle();
    expect(view.state.filtered.every((f) => f.coin == 'BTC'), isTrue);
    expect(view.state.visibleCount, 10);
  });

  test('an arriving exact symbol does not hide prefix matches', () async {
    feed.onLive(
      ParsedFills.parse([rawFill(time: 21, tid: 21, coin: 'SOLX')]),
      1,
    );
    await settle();
    view.add(const TradeFeedSymbolChanged('sol'));
    await settle();
    expect(view.state.visibleCount, 1);

    feed.onLive(
      ParsedFills.parse([rawFill(time: 22, tid: 22, coin: 'SOL')]),
      1,
    );
    await settle();
    expect(view.state.visibleCount, 2);
  });

  test('scrolled down: new fills are held back and counted', () async {
    view.add(const TradeFeedScrolled(500));
    await settle();
    final firstVisible = view.state.visibleAt(0);

    feed.onLive(
      ParsedFills.parse([
        rawFill(time: 21, tid: 21),
        rawFill(time: 22, tid: 22),
      ]),
      1,
    );
    await settle();
    expect(view.state.pending, 2);
    expect(
      view.state.visibleAt(0),
      firstVisible,
      reason: 'rows must not shift under the user',
    );

    view.add(const TradeFeedLatestShown());
    await settle();
    expect(view.state.pending, 0);
    expect(view.state.visibleAt(0).time, 22);
  });

  test('closing the view detaches from the wallet feed', () async {
    // Detach trims to idle retention; just verify it does not throw and the
    // feed keeps working afterwards.
    await view.close();
    feed.onLive(ParsedFills.parse([rawFill(time: 30, tid: 30)]), 1);
    await settle();
    expect(feed.current.latest?.time, 30);
  });
}
