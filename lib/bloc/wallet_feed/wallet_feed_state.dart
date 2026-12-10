part of 'wallet_feed_bloc.dart';

enum HistoryStatus { notLoaded, loading, loaded, error }

enum SyncStatus {
  /// No snapshot on the current connection yet.
  waiting,

  /// Snapshot received and data is contiguous with what we hold.
  live,

  /// Fetching fills missed while disconnected/backgrounded.
  recovering,
}

/// A time range (exchange ms, inclusive) where fills may be missing.
class SyncGap extends Equatable {
  const SyncGap(this.from, this.to, this.reason);
  final int from;
  final int to;
  final String reason;

  @override
  List<Object?> get props => [from, to, reason];
}

/// Immutable view of one wallet's fills and sync status.
class WalletFeedState extends Equatable {
  const WalletFeedState({
    this.fills = const [],
    this.version = 0,
    this.historyStatus = HistoryStatus.notLoaded,
    this.historyError,
    this.reachedStart = false,
    this.loadingOlder = false,
    this.olderError,
    this.syncStatus = SyncStatus.waiting,
    this.gaps = const [],
    this.snapshotSeen = false,
    this.malformedCount = 0,
  });

  /// Newest first. A new list instance whenever [version] changes.
  final List<Fill> fills;

  /// Increments whenever [fills] changes. Equality uses this instead of a
  /// deep comparison of up to 10k fills.
  final int version;
  final HistoryStatus historyStatus;
  final String? historyError;
  final bool reachedStart;
  final bool loadingOlder;
  final String? olderError;
  final SyncStatus syncStatus;
  final List<SyncGap> gaps;
  final bool snapshotSeen;
  final int malformedCount;

  Fill? get latest => fills.isEmpty ? null : fills.first;

  /// True once any source has told us about this wallet's recent fills.
  bool get hasLoadedSomething =>
      snapshotSeen || historyStatus == HistoryStatus.loaded;

  @override
  List<Object?> get props => [
    version,
    historyStatus,
    historyError,
    reachedStart,
    loadingOlder,
    olderError,
    syncStatus,
    gaps,
    snapshotSeen,
    malformedCount,
  ];
}
