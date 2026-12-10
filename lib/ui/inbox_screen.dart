import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../bloc/alerts/alerts_bloc.dart';
import '../core/format.dart';
import 'session_gate.dart';
import 'widgets.dart';

class InboxScreen extends StatelessWidget {
  const InboxScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SessionGate(
      builder: (context, session) {
        final alerts = context.read<AlertsBloc>();
        return Scaffold(
          appBar: AppBar(
            title: const Text('Alerts'),
            actions: [
              IconButton(
                tooltip: 'Mark all read',
                icon: const Icon(Icons.done_all),
                onPressed: () => alerts.add(const AlertsAllMarkedRead()),
              ),
              IconButton(
                tooltip: 'Clear inbox',
                icon: const Icon(Icons.delete_sweep_outlined),
                onPressed: () => alerts.add(const AlertsInboxCleared()),
              ),
            ],
          ),
          body: SafeArea(
            child: BlocBuilder<AlertsBloc, AlertsState>(
              buildWhen: (a, b) => a.inbox != b.inbox,
              builder: (context, state) {
                final items = state.inbox;
                if (items.isEmpty) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'No alerts yet. Set a threshold from a wallet\'s alert '
                        'settings; matching live trades appear here.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }
                return ListView.separated(
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, i) {
                    final a = items[i];
                    return ListTile(
                      leading: Icon(
                        a.read
                            ? Icons.notifications_none
                            : Icons.notifications_active,
                      ),
                      title: Text(
                        '${safeText(a.label)}: ${safeText(a.coin)} '
                        '${formatUsd(a.notional)}',
                        style: a.read
                            ? null
                            : const TextStyle(fontWeight: FontWeight.bold),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Row(
                        children: [
                          SideChip(a.side),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '${safeText(a.sz)} @ ${safeText(a.px)} · '
                              '${formatFillTime(a.fillTime)} · '
                              '≥ ${formatUsdCompact(a.threshold)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      onTap: () {
                        alerts.add(AlertMarkedRead(a.id));
                        context.push('/wallets/${a.address}');
                      },
                    );
                  },
                );
              },
            ),
          ),
        );
      },
    );
  }
}
