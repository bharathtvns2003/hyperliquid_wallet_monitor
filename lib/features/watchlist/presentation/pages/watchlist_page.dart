import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'package:wallet_monitor/core/config/core_text.dart';
import 'package:wallet_monitor/core/config/wallet_registry.dart';
import 'package:wallet_monitor/core/widgets/content_width.dart';
import 'package:wallet_monitor/core/widgets/info_banner.dart';
import 'package:wallet_monitor/features/alerts/presentation/widgets/inbox_button.dart';
import 'package:wallet_monitor/features/auth/presentation/widgets/session_menu.dart';
import 'package:wallet_monitor/features/connection/presentation/widgets/socket_banner.dart';
import 'package:wallet_monitor/features/trades/presentation/providers/wallet_feeds.dart';
import 'package:wallet_monitor/features/watchlist/presentation/watchlist_text.dart';
import 'package:wallet_monitor/features/watchlist/presentation/widgets/wallet_tile.dart';

class WatchlistPage extends StatelessWidget {
  const WatchlistPage({super.key});

  @override
  Widget build(BuildContext context) {
    final registry = context.read<WalletRegistry>();
    final feeds = context.read<WalletFeeds>();
    return Scaffold(
      appBar: AppBar(
        title: Text(context.watchlistText.title),
        actions: const [InboxButton(), SessionMenu()],
      ),
      body: SafeArea(
        child: ContentWidth(
          child: Column(
            children: [
              for (final e in registry.configErrors)
                InfoBanner(
                  text: context.watchlistText.configError(
                    error: context.coreText.walletConfig.of(e),
                  ),
                  icon: Icons.warning_amber,
                ),
              const SocketBanner(),
              Expanded(
                child: registry.wallets.isEmpty
                    ? Center(child: Text(context.watchlistText.noWallets))
                    : ListView.separated(
                        itemCount: registry.wallets.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (context, i) {
                          final feed = feeds[registry.wallets[i].address];
                          if (feed == null) return const SizedBox.shrink();
                          return BlocProvider.value(
                            value: feed,
                            child: const WalletTile(),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
