import 'package:wallet_monitor/core/config/entities/wallet_info.dart';
import 'package:wallet_monitor/core/hyperliquid/entities/fill.dart';
import 'package:wallet_monitor/features/alerts/domain/entities/alert_checkpoint.dart';
import 'package:wallet_monitor/features/alerts/domain/entities/alert_item.dart';
import 'package:wallet_monitor/features/alerts/domain/entities/alert_rule.dart';
import 'package:wallet_monitor/features/alerts/domain/rules/threshold_rules.dart';

typedef AlertMatch = ({List<AlertItem> created, bool checkpointMoved});

// Live fills -> new alerts, newest first. Every unseen fill advances the
// checkpoint, even with no rule, so turning a rule on later doesn't fire
// for old fills. No I/O; the caller persists the checkpoint.
AlertMatch matchFills({
  required WalletInfo wallet,
  required List<Fill> fills,
  required AlertCheckpoint checkpoint,
  required AlertRule? rule,
  required Set<String> existingIds,
  required int now,
}) {
  // oldest first, so the high-water mark only moves forward
  final sorted = List.of(fills)..sort((a, b) => b.compareTo(a));
  final seen = {...existingIds};
  final created = <AlertItem>[];
  var moved = false;
  for (final f in sorted) {
    if (checkpoint.isProcessed(f)) continue;
    moved = checkpoint.advance(f) || moved;
    if (rule == null || !rule.enabled) continue;
    if (f.time < rule.activatedAt) continue;
    if (!meetsThreshold(px: f.px, sz: f.sz, threshold: rule.threshold)) {
      continue;
    }
    final id = '${wallet.address}|${f.key}';
    if (!seen.add(id)) continue;
    created.add(
      AlertItem(
        id: id,
        address: wallet.address,
        label: wallet.label,
        coin: f.coin,
        side: f.side,
        px: f.px,
        sz: f.sz,
        notional: f.notional,
        threshold: rule.threshold,
        fillTime: f.time,
        createdAt: now,
      ),
    );
  }
  return (created: created.reversed.toList(), checkpointMoved: moved);
}

// Snapshot fills never alert, but they count as seen.
bool advancePastAll(AlertCheckpoint checkpoint, List<Fill> fills) {
  var moved = false;
  for (final f in fills) {
    moved = checkpoint.advance(f) || moved;
  }
  return moved;
}
