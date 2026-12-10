import 'package:material_ui/material_ui.dart';

import 'package:wallet_monitor/core/hyperliquid/entities/fill.dart';
import 'package:wallet_monitor/core/hyperliquid/entities/fill_side.dart';
import 'package:wallet_monitor/core/theme/hl_colors.dart';
import 'package:wallet_monitor/core/utils/format.dart';
import 'package:wallet_monitor/core/widgets/side_chip.dart';
import 'package:wallet_monitor/features/trades/presentation/trades_text.dart';

/// Row height at the default text size: card + vertical gap.
const double kFillRowExtent = 88;

/// Fixed list extent. The three text lines grow with the system font size.
double fillRowExtent(BuildContext context) =>
    30 + MediaQuery.textScalerOf(context).scale(kFillRowExtent - 30);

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
      height: fillRowExtent(context),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: colors.bgCard,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: colors.borderMuted),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Row(
              children: [
                SideChip(fill.side),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            // The API's own direction ("Open Long",
                            // "Close Short"): buy/sell alone does not say
                            // whether a position was opened or closed.
                            child: Text.rich(
                              TextSpan(
                                text: safeText(fill.coin),
                                style: theme.titleSmall,
                                children: [
                                  if (fill.dir.isNotEmpty)
                                    TextSpan(
                                      text: '  ${safeText(fill.dir)}',
                                      style: meta,
                                    ),
                                ],
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            formatUsd(fill.notional),
                            style: theme.titleSmall?.copyWith(color: sideColor),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                      // A line each: sharing one cut the time off on phones.
                      Text(
                        formatFillTime(fill.time),
                        style: meta,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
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
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
