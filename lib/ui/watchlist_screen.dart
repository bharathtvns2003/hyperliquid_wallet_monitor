import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../bloc/wallet_feed/wallet_feed_bloc.dart';
import '../config/wallets.dart';
import '../core/address.dart';
import '../core/format.dart';
import 'session_gate.dart';
import 'widgets.dart';

class WatchlistScreen extends StatelessWidget {
  const WatchlistScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final registry = context.read<WalletRegistry>();
    return SessionGate(
      builder: (context, session) => Scaffold(
        appBar: AppBar(
          title: const Text('Watchlist'),
          actions: const [InboxButton(), SessionMenu()],
        ),
        body: SafeArea(
          child: Column(
            children: [
              for (final e in registry.configErrors)
                InfoBanner(text: 'Config: $e', icon: Icons.warning_amber),
              const SocketBanner(),
              Expanded(
                child: registry.wallets.isEmpty
                    ? const Center(child: Text('No wallets configured.'))
                    : ListView.separated(
                        itemCount: registry.wallets.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (context, i) {
                          final feed = session.feedFor(
                            registry.wallets[i].address,
                          );
                          if (feed == null) return const SizedBox.shrink();
                          return BlocProvider.value(
                            value: feed,
                            child: const _WalletTile(),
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

class _WalletTile extends StatelessWidget {
  const _WalletTile();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final wallet = context.read<WalletFeedBloc>().wallet;
    return InkWell(
      onTap: () => context.push('/wallets/${wallet.address}'),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    wallet.label,
                    style: theme.titleMedium,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const ConnectionBadge(),
              ],
            ),
            Text(shortenAddress(wallet.address), style: theme.bodySmall),
            const SizedBox(height: 6),
            // Only the latest trade matters here, so skip rebuilds for
            // fills that don't change it.
            BlocBuilder<WalletFeedBloc, WalletFeedState>(
              buildWhen: (a, b) =>
                  a.latest != b.latest ||
                  a.hasLoadedSomething != b.hasLoadedSomething,
              builder: (context, s) {
                final latest = s.latest;
                if (latest == null) {
                  return Text(
                    s.hasLoadedSomething
                        ? 'No perp fills returned by Hyperliquid'
                        : 'Waiting for data…',
                    style: theme.bodySmall,
                  );
                }
                return Row(
                  children: [
                    SideChip(latest.side),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${safeText(latest.coin)} ${safeText(latest.sz)} @ '
                        '${safeText(latest.px)} · ${formatUsd(latest.notional)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    RelativeTime(
                      latest.time,
                      prefix: 'Last trade ',
                      style: theme.bodySmall,
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
