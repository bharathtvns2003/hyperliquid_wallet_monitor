part of 'wallet_feed_bloc.dart';

sealed class WalletFeedEvent extends Equatable {
  const WalletFeedEvent();

  @override
  List<Object?> get props => [];
}

// From the session (socket + app lifecycle) ----------------------------------

/// First message of a subscription: the most recent fills (history only).
final class WalletFeedSnapshotReceived extends WalletFeedEvent {
  const WalletFeedSnapshotReceived(this.fills, this.connectionId);
  final ParsedFills fills;
  final int connectionId;

  @override
  List<Object?> get props => [fills, connectionId];
}

/// A streaming (non-snapshot) update on the current subscription.
final class WalletFeedLiveReceived extends WalletFeedEvent {
  const WalletFeedLiveReceived(this.fills, this.connectionId);
  final ParsedFills fills;
  final int connectionId;

  @override
  List<Object?> get props => [fills, connectionId];
}

/// The socket dropped or was stopped; the next snapshot is a new subscription.
final class WalletFeedSocketDown extends WalletFeedEvent {
  const WalletFeedSocketDown();
}

/// App backgrounded or profile signed out: drop in-flight work.
final class WalletFeedPaused extends WalletFeedEvent {
  const WalletFeedPaused();
}

/// App foregrounded: refresh history for an open wallet if needed.
final class WalletFeedResumed extends WalletFeedEvent {
  const WalletFeedResumed();
}

// From screens ---------------------------------------------------------------

/// A trade feed screen opened (raises retention, loads history).
final class WalletFeedAttached extends WalletFeedEvent {
  const WalletFeedAttached();
}

/// A trade feed screen closed (trims back to the idle window).
final class WalletFeedDetached extends WalletFeedEvent {
  const WalletFeedDetached();
}

/// Load (or retry) the recent history window.
final class WalletFeedHistoryRequested extends WalletFeedEvent {
  const WalletFeedHistoryRequested();
}

/// Load fills older than the current window.
final class WalletFeedOlderRequested extends WalletFeedEvent {
  const WalletFeedOlderRequested();
}

/// Retry recovery of unrecovered gaps.
final class WalletFeedGapRetryRequested extends WalletFeedEvent {
  const WalletFeedGapRetryRequested();
}

// Internal -------------------------------------------------------------------

/// Applies queued fills and emits. Added on a short timer so bursts of live
/// fills produce one list rebuild, and after async work completes.
final class _WalletFeedFlushed extends WalletFeedEvent {
  const _WalletFeedFlushed();
}
