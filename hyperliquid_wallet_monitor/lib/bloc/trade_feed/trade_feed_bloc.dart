import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/fill.dart';
import '../transformers.dart';
import '../wallet_feed/wallet_feed_bloc.dart';

part 'trade_feed_event.dart';
part 'trade_feed_state.dart';

/// Scroll offsets (px) for holding back / revealing new fills.
const double _anchorBelow = 80;
const double _releaseAbove = 4;

/// Per-screen view of one [WalletFeedBloc]. Creating it marks the wallet as
/// viewed (loads history, raises retention); closing it releases that.
class TradeFeedBloc extends Bloc<TradeFeedEvent, TradeFeedState> {
  TradeFeedBloc(this.feed)
    : super(TradeFeedState(feed: feed.state, filtered: feed.state.fills)) {
    on<TradeFeedSymbolChanged>(
      _onSymbol,
      transformer: debounce(const Duration(milliseconds: 150)),
    );
    on<TradeFeedSideChanged>(_onSide);
    on<TradeFeedScrolled>(_onScrolled);
    on<TradeFeedLatestShown>(_onLatestShown);
    on<_TradeFeedSourceChanged>(_onSource);
    feed.add(const WalletFeedAttached());
    _sub = feed.stream.listen((s) => add(_TradeFeedSourceChanged(s)));
  }

  final WalletFeedBloc feed;
  late final StreamSubscription<WalletFeedState> _sub;

  void _onSymbol(TradeFeedSymbolChanged event, Emitter<TradeFeedState> emit) {
    final symbol = event.symbol.trim().toUpperCase();
    if (symbol == state.symbol) return;
    emit(_derive(state.feed, symbol, state.side, null, state.filterSeq + 1));
  }

  void _onSide(TradeFeedSideChanged event, Emitter<TradeFeedState> emit) {
    if (event.side == state.side) return;
    emit(
      _derive(state.feed, state.symbol, event.side, null, state.filterSeq + 1),
    );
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
    if (event.offset > _anchorBelow &&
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
    } else if (event.offset <= _releaseAbove && state.anchor != null) {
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

  TradeFeedState _derive(
    WalletFeedState feed,
    String symbol,
    FillSide? side,
    Fill? anchor,
    int filterSeq,
  ) {
    final List<Fill> filtered;
    if (symbol.isEmpty && side == null) {
      filtered = feed.fills;
    } else {
      filtered = [
        for (final f in feed.fills)
          if ((symbol.isEmpty || f.coin.toUpperCase() == symbol) &&
              (side == null || f.side == side))
            f,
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

  /// Number of fills in [list] (newest first) that sort before [anchor].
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
    if (!feed.isClosed) feed.add(const WalletFeedDetached());
    return super.close();
  }
}
