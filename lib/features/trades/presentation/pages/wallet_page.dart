import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'package:wallet_monitor/core/config/core_text.dart';
import 'package:wallet_monitor/core/config/wallet_registry.dart';
import 'package:wallet_monitor/core/utils/address.dart';
import 'package:wallet_monitor/core/widgets/message_page.dart';
import 'package:wallet_monitor/features/trades/data/repositories/trade_filters_repository.dart';
import 'package:wallet_monitor/features/trades/presentation/bloc/trade_feed/trade_feed_bloc.dart';
import 'package:wallet_monitor/features/trades/presentation/providers/wallet_feeds.dart';
import 'package:wallet_monitor/features/trades/presentation/trades_text.dart';
import 'package:wallet_monitor/features/trades/presentation/widgets/wallet_feed_view.dart';

class WalletPage extends StatelessWidget {
  const WalletPage({super.key, required this.rawAddress});

  final String rawAddress;

  @override
  Widget build(BuildContext context) {
    if (normalizeAddress(rawAddress) == null) {
      return MessagePage(
        title: context.tradesText.wallet.invalidTitle,
        message: context.tradesText.wallet.invalidMessage,
      );
    }
    final wallet = context.read<WalletRegistry>().byAddress(rawAddress);
    if (wallet == null) {
      return MessagePage(
        title: context.coreText.common.unknownWallet,
        message: context.tradesText.wallet.notConfigured(
          address: shortenAddress(rawAddress.toLowerCase()),
        ),
      );
    }
    final feed = context.read<WalletFeeds>()[wallet.address];
    if (feed == null) {
      return MessagePage(
        title: context.coreText.common.unknownWallet,
        message: context.tradesText.wallet.notConfigured(
          address: shortenAddress(wallet.address),
        ),
      );
    }
    return BlocProvider.value(
      key: ObjectKey(feed),
      value: feed,
      child: BlocProvider(
        // Attaches on create, detaches on close (screen popped / sign-out).
        create: (context) => TradeFeedBloc(
          feed.repository,
          filters: context.read<TradeFiltersRepository>(),
        ),
        child: WalletFeedView(wallet: wallet),
      ),
    );
  }
}
