import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:wallet_monitor/core/config/entities/wallet_info.dart';
import 'package:wallet_monitor/core/hyperliquid/entities/fill_side.dart';
import 'package:wallet_monitor/core/storage/app_storage.dart';
import 'package:wallet_monitor/features/trades/data/repositories/trade_filters_repository.dart';
import 'package:wallet_monitor/features/trades/data/repositories/wallet_feed_repository.dart';
import 'package:wallet_monitor/features/trades/domain/entities/trade_filters.dart';
import 'package:wallet_monitor/features/trades/presentation/bloc/trade_feed/trade_feed_bloc.dart';

import '../../../helpers.dart';

const addr = '0xf5d81a135f756ca16544e53c20fc20643ec3ad53';

void main() {
  late AppStorage storage;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    storage = await AppStorage.open();
  });

  test('round-trips and is scoped per profile', () async {
    final a = TradeFiltersRepository(profileId: 'a', storage: storage);
    final b = TradeFiltersRepository(profileId: 'b', storage: storage);
    await a.save(addr, const TradeFilters(symbol: 'BTC', side: FillSide.buy));
    expect(a.read(addr), const TradeFilters(symbol: 'BTC', side: FillSide.buy));
    expect(b.read(addr), const TradeFilters());
  });

  test('garbage in storage falls back to no filters', () async {
    await storage.setString(AppStorage.filtersKey('a', addr), '{"side": 7');
    final repo = TradeFiltersRepository(profileId: 'a', storage: storage);
    expect(repo.read(addr), const TradeFilters());
  });

  test('trade feed restores and saves filters', () async {
    final filters = TradeFiltersRepository(profileId: 'a', storage: storage);
    await filters.save(addr, const TradeFilters(symbol: 'ETH'));
    final feed = WalletFeedRepository(
      wallet: const WalletInfo(label: 'T1', address: addr),
      remote: failingFillsRemote(),
    );
    final bloc = TradeFeedBloc(feed, filters: filters);
    expect(bloc.state.symbol, 'ETH');

    bloc.add(const TradeFeedSideChanged(FillSide.sell));
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(
      filters.read(addr),
      const TradeFilters(symbol: 'ETH', side: FillSide.sell),
    );
    await bloc.close();
    feed.dispose();
  });
}
