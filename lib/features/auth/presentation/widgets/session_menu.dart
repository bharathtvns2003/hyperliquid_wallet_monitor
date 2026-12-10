import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'package:wallet_monitor/core/routing/app_routes.dart';
import 'package:wallet_monitor/core/routing/navigation.dart';
import 'package:wallet_monitor/features/auth/presentation/auth_text.dart';
import 'package:wallet_monitor/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:wallet_monitor/features/auth/presentation/models/session_menu_action.dart';

class SessionMenu extends StatelessWidget {
  const SessionMenu({super.key});

  @override
  Widget build(BuildContext context) {
    final name = context.select((AuthBloc b) => b.state.profile?.name);
    return PopupMenuButton<SessionMenuAction>(
      tooltip: context.authText.menu.tooltip,
      icon: const Icon(Icons.menu),
      onSelected: (action) {
        final auth = context.read<AuthBloc>();
        switch (action) {
          case SessionMenuAction.diagnostics:
            Navigation.push(AppRoutes.diagnostics);
          case SessionMenuAction.switchProfile:
            auth.add(
              const AuthSignOutRequested(reason: SignOutReason.signedOut),
            );
          case SessionMenuAction.reset:
            auth.add(const AuthSignOutRequested(reason: SignOutReason.reset));
        }
      },
      itemBuilder: (context) => [
        PopupMenuItem(
          enabled: false,
          child: Text(
            context.authText.menu.signedInAs(
              name: name ?? context.authText.menu.noName,
            ),
          ),
        ),
        PopupMenuItem(
          value: SessionMenuAction.diagnostics,
          child: Text(context.authText.menu.diagnostics),
        ),
        PopupMenuItem(
          value: SessionMenuAction.switchProfile,
          child: Text(context.authText.menu.switchProfile),
        ),
        PopupMenuItem(
          value: SessionMenuAction.reset,
          child: Text(context.authText.menu.resetSession),
        ),
      ],
    );
  }
}
