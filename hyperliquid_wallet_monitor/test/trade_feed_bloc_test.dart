import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:wallet_monitor/bloc/trade_feed/trade_feed_bloc.dart';
import 'package:wallet_monitor/bloc/wallet_feed/wallet_feed_bloc.dart';
import 'package:wallet_monitor/config/wallets.dart';
import 'package:wallet_monitor/data/fill.dart';
import 'package:wallet_monitor/data/hyperliquid_api.dart';

import 'helpers.dart';

const addr = '0xf5d81a135f756ca16544e53c20fc20643ec3ad53';

Future<void> settle() =>
    Future<void>.delayed(const Duration(milliseconds: 250));

void main() {
  late WalletFeedBloc feed;
  late TradeFeedBloc view;

  setUp(() async {
    // History fails so only the snapshot/live data below is present.
    feed = WalletFeedBloc(
      wallet: const WalletInfo(label: 'T1', address: addr),
      api: HyperliquidApi(
        client: MockClient((_) async => http.Response('down', 500)),
      ),
    );
    feed.add(
      WalletFeedSnapshotReceived(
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
      ),
    );
    view = TradeFeedBloc(feed);
    await settle();
  });

  tearDown(() async {
    await view.close();
    await feed.close();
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

  test('scrolled down: new fills are held back and counted', () async {
    view.add(const TradeFeedScrolled(500));
    await settle();
    final firstVisible = view.state.visibleAt(0);

    feed.add(
      WalletFeedLiveReceived(
        ParsedFills.parse([
          rawFill(time: 21, tid: 21),
          rawFill(time: 22, tid: 22),
        ]),
        1,
      ),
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
    feed.add(
      WalletFeedLiveReceived(
        ParsedFills.parse([rawFill(time: 30, tid: 30)]),
        1,
      ),
    );
    await settle();
    expect(feed.state.latest?.time, 30);
  });
}
