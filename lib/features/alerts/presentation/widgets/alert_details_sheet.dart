import 'package:material_ui/material_ui.dart';

import 'package:wallet_monitor/core/routing/app_routes.dart';
import 'package:wallet_monitor/core/routing/navigation.dart';
import 'package:wallet_monitor/core/utils/format.dart';
import 'package:wallet_monitor/core/widgets/side_chip.dart';
import 'package:wallet_monitor/features/alerts/domain/entities/alert_item.dart';
import 'package:wallet_monitor/features/alerts/presentation/alerts_text.dart';

/// Shows every field of [item] without truncation, with links to the wallet
/// and its alert rule. [context] must sit under a Navigator.
Future<void> showAlertDetails(BuildContext context, AlertItem item) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (_) => AlertDetailsSheet(item: item),
  );
}

class AlertDetailsSheet extends StatelessWidget {
  const AlertDetailsSheet({super.key, required this.item});

  final AlertItem item;

  void _go(BuildContext context, String location) {
    Navigator.of(context).pop();
    Navigation.open(location);
  }

  @override
  Widget build(BuildContext context) {
    final text = context.alertsText.details;
    final theme = Theme.of(context);
    final label = visibleText(item.label) ?? item.address;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              SideChip(item.side),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  text.title(coin: safeText(item.coin, maxLength: 64)),
                  style: theme.textTheme.titleLarge,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _Field(label: text.wallet, value: label),
          _Field(label: text.address, value: item.address, selectable: true),
          _Field(label: text.value, value: formatUsd(item.notional)),
          _Field(label: text.size, value: safeText(item.sz, maxLength: 64)),
          _Field(label: text.price, value: safeText(item.px, maxLength: 64)),
          _Field(label: text.threshold, value: formatUsd(item.threshold)),
          _Field(label: text.tradedAt, value: formatFillTime(item.fillTime)),
          _Field(label: text.alertedAt, value: formatFillTime(item.createdAt)),
          const SizedBox(height: 16),
          FilledButton.icon(
            icon: const Icon(Icons.account_balance_wallet_outlined),
            label: Text(text.openWallet),
            onPressed: () => _go(context, AppRoutes.wallet(item.address)),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            icon: const Icon(Icons.tune),
            label: Text(text.editRule),
            onPressed: () => _go(context, AppRoutes.walletAlert(item.address)),
          ),
        ],
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({
    required this.label,
    required this.value,
    this.selectable = false,
  });

  final String label;
  final String value;
  final bool selectable;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: selectable
                ? SelectableText(value, style: theme.textTheme.bodyMedium)
                : Text(value, style: theme.textTheme.bodyMedium),
          ),
        ],
      ),
    );
  }
}
