part of 'wallet_feed_bloc.dart';

class WalletFeedState extends Equatable {
  const WalletFeedState({required this.feed});

  final FeedSnapshot feed;

  @override
  List<Object?> get props => [feed];
}
