import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'package:wallet_monitor/core/routing/app_routes.dart';
import 'package:wallet_monitor/core/routing/navigation.dart';
import 'package:wallet_monitor/core/utils/format.dart';
import 'package:wallet_monitor/core/widgets/content_width.dart';
import 'package:wallet_monitor/core/widgets/side_chip.dart';
import 'package:wallet_monitor/features/alerts/presentation/alerts_text.dart';
import 'package:wallet_monitor/features/alerts/presentation/bloc/alerts/alerts_bloc.dart';
import 'package:wallet_monitor/features/alerts/presentation/widgets/alert_details_sheet.dart';

class InboxPage extends StatelessWidget {
  const InboxPage({super.key});

  @override
  Widget build(BuildContext context) {
    final alerts = context.read<AlertsBloc>();
    return Scaffold(
      appBar: AppBar(
        title: Text(context.alertsText.inbox.title),
        actions: [
          IconButton(
            tooltip: context.alertsText.inbox.markAllRead,
            icon: const Icon(Icons.done_all),
            onPressed: () => alerts.add(const AlertsAllMarkedRead()),
          ),
          IconButton(
            tooltip: context.alertsText.inbox.clear,
            icon: const Icon(Icons.delete_sweep_outlined),
            onPressed: () => alerts.add(const AlertsInboxCleared()),
          ),
        ],
      ),
      body: SafeArea(
        child: ContentWidth(
          child: BlocBuilder<AlertsBloc, AlertsState>(
            buildWhen: (a, b) => a.inbox != b.inbox,
            builder: (context, state) {
              final items = state.inbox;
              if (items.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      context.alertsText.inbox.empty,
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
                      context.alertsText.inbox.itemTitle(
                        label: safeText(a.label, maxLength: 64),
                        coin: safeText(a.coin),
                        usd: formatUsd(a.notional),
                      ),
                      style: a.read
                          ? null
                          : const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    isThreeLine: true,
                    subtitle: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: SideChip(a.side),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            context.alertsText.inbox.itemSubtitle(
                              sz: safeText(a.sz),
                              px: safeText(a.px),
                              time: formatFillTime(a.fillTime),
                              threshold: formatUsdCompact(a.threshold),
                            ),
                          ),
                        ),
                      ],
                    ),
                    // Opening an alert goes to its wallet. Every field of
                    // the alert is one tap away on the info button.
                    trailing: IconButton(
                      tooltip: context.alertsText.inbox.details,
                      icon: const Icon(Icons.info_outline),
                      onPressed: () {
                        if (!a.read) alerts.add(AlertMarkedRead(a.id));
                        showAlertDetails(context, a);
                      },
                    ),
                    onTap: () {
                      if (!a.read) alerts.add(AlertMarkedRead(a.id));
                      Navigation.open(AppRoutes.wallet(a.address));
                    },
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }
}
