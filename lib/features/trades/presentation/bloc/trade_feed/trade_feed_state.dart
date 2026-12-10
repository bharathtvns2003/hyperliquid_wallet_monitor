part of 'trade_feed_bloc.dart';

// Filtered fills. anchor holds back newer ones while you're scrolled down.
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

  final FeedSnapshot feed;
  final String symbol;
  final FillSide? side;

  final Fill? anchor; // null when you're at the top

  final List<Fill> filtered; // not in props; rebuilt from feed + filters

  final int pending; // "N new trades"

  final int
  filterSeq; // bumps when filters change, so the list jumps to the top

  bool get hasFilters => symbol.isNotEmpty || side != null;
  int get visibleCount => filtered.length - pending;
  Fill visibleAt(int i) => filtered[pending + i];

  @override
  List<Object?> get props => [feed, symbol, side, anchor, pending, filterSeq];
}
