part of 'wallet_feed_bloc.dart';

sealed class WalletFeedEvent extends Equatable {
  const WalletFeedEvent();

  @override
  List<Object?> get props => [];
}

final class WalletFeedHistoryRetried extends WalletFeedEvent {
  const WalletFeedHistoryRetried();
}

final class WalletFeedRefreshRequested extends WalletFeedEvent {
  const WalletFeedRefreshRequested();
}

final class WalletFeedRefreshErrorCleared extends WalletFeedEvent {
  const WalletFeedRefreshErrorCleared();
}

final class WalletFeedOlderRequested extends WalletFeedEvent {
  const WalletFeedOlderRequested();
}

final class WalletFeedGapRetryRequested extends WalletFeedEvent {
  const WalletFeedGapRetryRequested();
}

// The repository published a new snapshot.
final class _WalletFeedChanged extends WalletFeedEvent {
  const _WalletFeedChanged(this.feed);
  final FeedSnapshot feed;

  @override
  List<Object?> get props => [feed];
}
