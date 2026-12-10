import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'package:wallet_monitor/core/routing/app_routes.dart';
import 'package:wallet_monitor/core/routing/navigation.dart';
import 'package:wallet_monitor/features/alerts/presentation/alerts_text.dart';
import 'package:wallet_monitor/features/alerts/presentation/bloc/alerts/alerts_bloc.dart';

class InboxButton extends StatelessWidget {
  const InboxButton({super.key});

  @override
  Widget build(BuildContext context) {
    final unread = context.select((AlertsBloc b) => b.state.unreadCount);
    return IconButton(
      tooltip: unread == 0
          ? context.alertsText.inbox.title
          : context.alertsText.inbox.titleWithUnread(n: unread),
      onPressed: () => Navigation.push(AppRoutes.alerts),
      icon: Badge(
        isLabelVisible: unread > 0,
        label: Text(
          unread > 99 ? context.alertsText.inbox.badgeOverflow : '$unread',
        ),
        child: const Icon(Icons.notifications_outlined),
      ),
    );
  }
}
