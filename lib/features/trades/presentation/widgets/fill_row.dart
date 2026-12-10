import 'package:material_ui/material_ui.dart';

import 'package:wallet_monitor/core/hyperliquid/entities/fill.dart';
import 'package:wallet_monitor/core/hyperliquid/entities/fill_side.dart';
import 'package:wallet_monitor/core/theme/hl_colors.dart';
import 'package:wallet_monitor/core/utils/format.dart';
import 'package:wallet_monitor/core/widgets/side_chip.dart';
import 'package:wallet_monitor/features/trades/presentation/trades_text.dart';

/// Fixed list extent: card + vertical gap. Keep in sync with [FillRow] padding.
const double kFillRowExtent = 88;

class FillRow extends StatelessWidget {
  const FillRow(this.fill, {super.key});
  final Fill fill;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final colors = HlColors.of(context);
    final sideColor = fill.side == FillSide.buy ? colors.green : colors.red;
    final meta = theme.bodySmall?.copyWith(
      color: colors.textSecondary,
      fontSize: 12,
      height: 1.25,
    );
    return SizedBox(
      height: kFillRowExtent,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: colors.bgCard,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: colors.borderMuted),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                SideChip(fill.side),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              safeText(fill.coin),
                              style: theme.titleSmall,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            formatUsd(fill.notional),
                            style: theme.titleSmall?.copyWith(
                              color: sideColor,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              formatFillTime(fill.time),
                              style: meta,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            context.tradesText.list.fillSize(
                              sz: safeText(fill.sz),
                              px: safeText(fill.px),
                            ),
                            style: meta,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
