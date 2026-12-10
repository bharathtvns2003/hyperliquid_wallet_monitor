import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:wallet_monitor/core/hyperliquid/entities/fill.dart';
import 'package:wallet_monitor/core/hyperliquid/entities/fill_side.dart';
import 'package:wallet_monitor/core/utils/event_transformers.dart';
import 'package:wallet_monitor/features/trades/data/repositories/trade_filters_repository.dart';
import 'package:wallet_monitor/features/trades/data/repositories/wallet_feed_repository.dart';
import 'package:wallet_monitor/features/trades/domain/entities/feed_snapshot.dart';
import 'package:wallet_monitor/features/trades/domain/entities/trade_filters.dart';

part 'trade_feed_event.dart';
part 'trade_feed_state.dart';

// px. Past this we hold new rows; back near the top we show them.
const double kTradeFeedAnchorBelow = 80;
const double kTradeFeedReleaseAbove = 4;

// Screen-local view of a wallet feed. Create attaches, close detaches.
class TradeFeedBloc extends Bloc<TradeFeedEvent, TradeFeedState> {
  // `filters` restores the wallet's last symbol / side and saves changes.
  TradeFeedBloc(this.repository, {TradeFiltersRepository? filters})
    : _filters = filters,
      super(_initial(repository, filters)) {
    on<TradeFeedSymbolChanged>(
      _onSymbol,
      transformer: debounce(const Duration(milliseconds: 150)),
    );
    on<TradeFeedSideChanged>(_onSide);
    on<TradeFeedScrolled>(_onScrolled);
    on<TradeFeedLatestShown>(_onLatestShown);
    on<_TradeFeedSourceChanged>(_onSource);
    _sub = repository.snapshots.listen((s) => add(_TradeFeedSourceChanged(s)));
    repository.attach();
  }

  final WalletFeedRepository repository;
  final TradeFiltersRepository? _filters;
  late final StreamSubscription<FeedSnapshot> _sub;
  Future<void> _saves = Future<void>.value();

  static TradeFeedState _initial(
    WalletFeedRepository repository,
    TradeFiltersRepository? filters,
  ) {
    final saved =
        filters?.read(repository.wallet.address) ?? const TradeFilters();
    return _derive(repository.current, saved.symbol, saved.side, null, 0);
  }

  Future<void> _save(TradeFeedState s) {
    final filters = _filters;
    if (filters == null) return Future<void>.value();
    final write = _saves.then(
      (_) => filters.save(
        repository.wallet.address,
        TradeFilters(symbol: s.symbol, side: s.side),
      ),
    );
    _saves = write.catchError((Object _) {});
    return write;
  }

  Future<void> _onSymbol(
    TradeFeedSymbolChanged event,
    Emitter<TradeFeedState> emit,
  ) async {
    final symbol = event.symbol.trim().toUpperCase();
    if (symbol == state.symbol) return;
    emit(_derive(state.feed, symbol, state.side, null, state.filterSeq + 1));
    await _save(state);
  }

  Future<void> _onSide(
    TradeFeedSideChanged event,
    Emitter<TradeFeedState> emit,
  ) async {
    if (event.side == state.side) return;
    emit(
      _derive(state.feed, state.symbol, event.side, null, state.filterSeq + 1),
    );
    await _save(state);
  }

  void _onSource(_TradeFeedSourceChanged event, Emitter<TradeFeedState> emit) {
    emit(
      _derive(
        event.feed,
        state.symbol,
        state.side,
        state.anchor,
        state.filterSeq,
      ),
    );
  }

  void _onScrolled(TradeFeedScrolled event, Emitter<TradeFeedState> emit) {
    if (event.offset > kTradeFeedAnchorBelow &&
        state.anchor == null &&
        state.filtered.isNotEmpty) {
      emit(
        _derive(
          state.feed,
          state.symbol,
          state.side,
          state.filtered.first,
          state.filterSeq,
        ),
      );
    } else if (event.offset <= kTradeFeedReleaseAbove && state.anchor != null) {
      _onLatestShown(const TradeFeedLatestShown(), emit);
    }
  }

  void _onLatestShown(
    TradeFeedLatestShown event,
    Emitter<TradeFeedState> emit,
  ) {
    if (state.anchor == null) return;
    emit(_derive(state.feed, state.symbol, state.side, null, state.filterSeq));
  }

  static TradeFeedState _derive(
    FeedSnapshot feed,
    String symbol,
    FillSide? side,
    Fill? anchor,
    int filterSeq,
  ) {
    final List<Fill> filtered;
    if (symbol.isEmpty && side == null) {
      filtered = feed.fills;
    } else {
      // A symbol this wallet traded matches exactly ("ETH" is not "ETHFI").
      // Anything else is a prefix, so "BT" finds BTC while typing.
      final exact =
          symbol.isNotEmpty &&
          feed.fills.any((f) => f.coin.toUpperCase() == symbol);
      bool symbolMatches(Fill f) {
        if (symbol.isEmpty) return true;
        final coin = f.coin.toUpperCase();
        return exact ? coin == symbol : coin.startsWith(symbol);
      }

      filtered = [
        for (final f in feed.fills)
          if (symbolMatches(f) && (side == null || f.side == side)) f,
      ];
    }
    var pending = anchor == null ? 0 : _countNewer(filtered, anchor);
    // The feed was reset under us; nothing older than the anchor remains.
    if (anchor != null && pending == filtered.length) {
      anchor = null;
      pending = 0;
    }
    return TradeFeedState(
      feed: feed,
      symbol: symbol,
      side: side,
      anchor: anchor,
      filtered: filtered,
      pending: pending,
      filterSeq: filterSeq,
    );
  }

  static int _countNewer(List<Fill> list, Fill anchor) {
    var lo = 0, hi = list.length;
    while (lo < hi) {
      final mid = (lo + hi) >> 1;
      if (list[mid].compareTo(anchor) < 0) {
        lo = mid + 1;
      } else {
        hi = mid;
      }
    }
    return lo;
  }

  @override
  Future<void> close() async {
    await _sub.cancel();
    if (!repository.isDisposed) repository.detach();
    return super.close();
  }
}
