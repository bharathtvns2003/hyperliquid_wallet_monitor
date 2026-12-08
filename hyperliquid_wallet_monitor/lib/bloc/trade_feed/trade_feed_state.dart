part of 'trade_feed_bloc.dart';

/// What the trade feed list shows: the wallet's fills after filters, with
/// fills newer than [anchor] held back while the user is scrolled down so
/// rows do not shift under them.
class TradeFeedState extends Equatable {
  const TradeFeedState({
    required this.feed,
    this.symbol = '',
    this.side,
    this.anchor,
    this.filtered = const [],
    this.pending = 0,
    this.filterSeq = 0,
  });

  final WalletFeedState feed;
  final String symbol;
  final FillSide? side;

  /// Newest visible fill while scrolled away from the top; null at the top.
  final Fill? anchor;

  /// Fills matching the filters, newest first. Derived from [feed], [symbol]
  /// and [side], so it is not part of equality.
  final List<Fill> filtered;

  /// Matching fills newer than [anchor] (the "N new trades" count).
  final int pending;

  /// Increments when filters change so the view can jump to the top.
  final int filterSeq;

  bool get hasFilters => symbol.isNotEmpty || side != null;
  int get visibleCount => filtered.length - pending;
  Fill visibleAt(int i) => filtered[pending + i];

  @override
  List<Object?> get props => [feed, symbol, side, anchor, pending, filterSeq];
}
