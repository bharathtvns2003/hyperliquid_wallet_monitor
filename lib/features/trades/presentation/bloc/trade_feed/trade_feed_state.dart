part of 'trade_feed_bloc.dart';

// Filtered fills. anchor holds back newer ones while you're scrolled down.
class TradeFeedState extends Equatable {
  const TradeFeedState({
    required this.feed,
    this.symbol = '',
    this.symbolExact,
    this.side,
    this.anchor,
    this.filtered = const [],
    this.pending = 0,
    this.filterSeq = 0,
  });

  final FeedSnapshot feed;
  final String symbol;

  // Exact or prefix match. Decided when fills are first available and kept
  // until the symbol changes, so arriving fills never hide rows.
  final bool? symbolExact;
  final FillSide? side;

  final Fill? anchor; // null when you're at the top

  final List<Fill> filtered; // not in props; rebuilt from feed + filters

  final int pending; // "N new trades"

  final int
  filterSeq; // bumps when filters change, so the list jumps to the top

  // Nullable fields take a closure, so `() => null` clears them and leaving
  // the argument out keeps them.
  TradeFeedState copyWith({
    FeedSnapshot? feed,
    String? symbol,
    bool? Function()? symbolExact,
    FillSide? Function()? side,
    Fill? Function()? anchor,
    List<Fill>? filtered,
    int? pending,
    int? filterSeq,
  }) => TradeFeedState(
    feed: feed ?? this.feed,
    symbol: symbol ?? this.symbol,
    symbolExact: symbolExact != null ? symbolExact() : this.symbolExact,
    side: side != null ? side() : this.side,
    anchor: anchor != null ? anchor() : this.anchor,
    filtered: filtered ?? this.filtered,
    pending: pending ?? this.pending,
    filterSeq: filterSeq ?? this.filterSeq,
  );

  bool get hasFilters => symbol.isNotEmpty || side != null;
  int get visibleCount => filtered.length - pending;
  Fill visibleAt(int i) => filtered[pending + i];

  @override
  List<Object?> get props => [
    feed,
    symbol,
    symbolExact,
    side,
    anchor,
    pending,
    filterSeq,
  ];
}
