import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../bloc/auth/auth_bloc.dart';
import '../bloc/connection/connection_bloc.dart';
import '../core/format.dart';
import '../core/perf.dart';
import 'session_gate.dart';

/// Read-only view of sync, retention, checkpoints and timing measurements.
/// Snapshot on open; use the refresh action to update.
class DiagnosticsScreen extends StatefulWidget {
  const DiagnosticsScreen({super.key});

  @override
  State<DiagnosticsScreen> createState() => _DiagnosticsScreenState();
}

class _DiagnosticsScreenState extends State<DiagnosticsScreen> {
  @override
  Widget build(BuildContext context) {
    return SessionGate(
      builder: (context, session) {
        final s = context.read<ConnectionBloc>().state;
        final profile = context.read<AuthBloc>().state.profile;
        final theme = Theme.of(context).textTheme;
        final mono = theme.bodySmall?.copyWith(fontFamily: 'monospace');
        return Scaffold(
          appBar: AppBar(
            title: const Text('Diagnostics'),
            actions: [
              IconButton(
                tooltip: 'Refresh',
                icon: const Icon(Icons.refresh),
                onPressed: () => setState(() {}),
              ),
            ],
          ),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text('Profile: ${profile?.name}'),
                Text(
                  'Socket: ${s.status.name}'
                  '${s.lastError != null ? ' (${s.lastError})' : ''}',
                ),
                if (s.lastMessageAt != null)
                  Text(
                    'Last frame from server: '
                    '${formatRelative(s.lastMessageAt!.millisecondsSinceEpoch)}',
                  ),
                Text(
                  'REST weight used (last 60s): '
                  '${session.api.limiter.usedLastMinute} / '
                  '${session.api.limiter.budgetPerMinute} budget (API limit 1200)',
                ),
                const Divider(),
                for (final feed in session.feeds.values) ...[
                  Text(feed.wallet.label, style: theme.titleSmall),
                  Text(
                    'retained=${feed.state.fills.length} '
                    'history=${feed.state.historyStatus.name} '
                    'sync=${feed.state.syncStatus.name} '
                    'gaps=${feed.state.gaps.length} '
                    'reachedStart=${feed.state.reachedStart}\n'
                    'historyApi=${feed.lastHistoryNetworkMs ?? '-'}ms '
                    'parse=${feed.lastHistoryParseMs ?? '-'}ms '
                    'malformed=${feed.state.malformedCount}\n'
                    'checkpoint=${_ckpt(session.alerts.checkpointFor(feed.wallet.address)?.time)} '
                    'keysAtTime=${session.alerts.checkpointFor(feed.wallet.address)?.keys.length ?? 0}',
                    style: mono,
                  ),
                  const SizedBox(height: 8),
                ],
                const Divider(),
                Text('Timings', style: theme.titleSmall),
                if (PerfLog.entries.isEmpty)
                  const Text('Open a wallet to record timings.'),
                for (final e in PerfLog.entries)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text('${e.label}: ${e.detail}', style: mono),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  static String _ckpt(int? t) => t == null || t == 0 ? '-' : formatFillTime(t);
}
