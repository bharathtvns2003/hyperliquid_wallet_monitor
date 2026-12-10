import 'package:material_ui/material_ui.dart';

import 'package:wallet_monitor/core/config/core_text.dart';
import 'package:wallet_monitor/core/hyperliquid/entities/fill_side.dart';
import 'package:wallet_monitor/core/theme/hl_colors.dart';

class SideChip extends StatelessWidget {
  const SideChip(this.side, {super.key});
  final FillSide side;

  @override
  Widget build(BuildContext context) {
    final colors = HlColors.of(context);
    final buy = side == FillSide.buy;
    final color = buy ? colors.green : colors.red;
    final bg = buy ? colors.greenMuted : colors.redSubtle;
    return Container(
      width: 44,
      height: 24,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Text(
        buy ? context.coreText.side.buy : context.coreText.side.sell,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          height: 1,
          color: color,
        ),
      ),
    );
  }
}
