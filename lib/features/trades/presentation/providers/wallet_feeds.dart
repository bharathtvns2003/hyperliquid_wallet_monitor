import 'package:wallet_monitor/features/trades/presentation/bloc/wallet_feed/wallet_feed_bloc.dart';

// The signed-in profile's feed bloc for each configured wallet, by address.
class WalletFeeds {
  WalletFeeds(Map<String, WalletFeedBloc> byAddress)
    : _byAddress = Map.unmodifiable(byAddress);

  final Map<String, WalletFeedBloc> _byAddress;

  WalletFeedBloc? operator [](String address) => _byAddress[address];
  Iterable<WalletFeedBloc> get all => _byAddress.values;
}
