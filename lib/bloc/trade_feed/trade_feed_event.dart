part of 'trade_feed_bloc.dart';

sealed class TradeFeedEvent extends Equatable {
  const TradeFeedEvent();

  @override
  List<Object?> get props => [];
}

/// Raw text from the symbol field (debounced, normalized to upper case).
final class TradeFeedSymbolChanged extends TradeFeedEvent {
  const TradeFeedSymbolChanged(this.symbol);
  final String symbol;

  @override
  List<Object?> get props => [symbol];
}

/// Null means both sides.
final class TradeFeedSideChanged extends TradeFeedEvent {
  const TradeFeedSideChanged(this.side);
  final FillSide? side;

  @override
  List<Object?> get props => [side];
}

/// The list's scroll offset changed.
final class TradeFeedScrolled extends TradeFeedEvent {
  const TradeFeedScrolled(this.offset);
  final double offset;

  @override
  List<Object?> get props => [offset];
}

/// Reveal fills that arrived while the user was scrolled down.
final class TradeFeedLatestShown extends TradeFeedEvent {
  const TradeFeedLatestShown();
}

final class _TradeFeedSourceChanged extends TradeFeedEvent {
  const _TradeFeedSourceChanged(this.feed);
  final WalletFeedState feed;

  @override
  List<Object?> get props => [feed];
}
