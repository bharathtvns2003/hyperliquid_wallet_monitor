import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'package:wallet_monitor/core/config/core_text.dart';
import 'package:wallet_monitor/core/theme/hl_colors.dart';
import 'package:wallet_monitor/core/widgets/relative_time.dart';
import 'package:wallet_monitor/features/connection/presentation/widgets/connection_badge.dart';
import 'package:wallet_monitor/features/trades/presentation/bloc/wallet_feed/wallet_feed_bloc.dart';

// Address, connection badge and time of the latest trade.
class WalletHeader extends StatelessWidget {
  const WalletHeader({super.key, required this.address});
  final String address;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SelectableText(
            address,
            style: theme.bodySmall?.copyWith(
              color: HlColors.of(context).textTertiary,
              fontFamily: 'monospace',
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              const ConnectionBadge(),
              const Spacer(),
              BlocSelector<WalletFeedBloc, WalletFeedState, int?>(
                selector: (s) => s.feed.latest?.time,
                builder: (context, t) => t == null
                    ? const SizedBox.shrink()
                    : RelativeTime(
                        t,
                        prefix: context.coreText.common.lastTradePrefix,
                        style: theme.bodySmall,
                      ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
