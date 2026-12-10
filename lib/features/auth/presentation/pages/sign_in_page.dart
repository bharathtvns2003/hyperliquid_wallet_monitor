import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'package:wallet_monitor/core/routing/app_routes.dart';
import 'package:wallet_monitor/core/routing/navigation.dart';
import 'package:wallet_monitor/core/theme/hl_colors.dart';
import 'package:wallet_monitor/core/widgets/content_width.dart';
import 'package:wallet_monitor/features/auth/config/demo_profiles.dart';
import 'package:wallet_monitor/features/auth/presentation/auth_text.dart';
import 'package:wallet_monitor/features/auth/presentation/bloc/auth_bloc.dart';

class SignInPage extends StatelessWidget {
  const SignInPage({super.key, this.pendingDestination});

  final String?
  pendingDestination; // where to go after sign-in, already checked

  @override
  Widget build(BuildContext context) {
    final reason = context.select((AuthBloc b) => b.state.signOutReason);
    final pending = pendingDestination;
    final text = Theme.of(context).textTheme;
    final colors = HlColors.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(context.authText.signIn.title)),
      body: SafeArea(
        child: ContentWidth(
          maxWidth: ContentWidth.narrow,
          padding: const EdgeInsets.all(24),
          child: ListView(
            children: [
              Text(
                context.authText.signIn.appName,
                style: text.headlineSmall?.copyWith(
                  color: colors.accent,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                context.authText.signIn.intro,
                style: text.bodyMedium?.copyWith(color: colors.textSecondary),
              ),
              if (reason != null) ...[
                const SizedBox(height: 16),
                Card(
                  child: ListTile(
                    leading: Icon(Icons.info_outline, color: colors.accent),
                    title: Text(context.authText.signOutReasons.of(reason)),
                  ),
                ),
              ],
              if (pending != null) ...[
                const SizedBox(height: 16),
                Card(
                  child: ListTile(
                    leading: Icon(Icons.link, color: colors.accent),
                    title: Text(context.authText.signIn.continueToLink),
                    subtitle: Text(
                      pending,
                      style: text.bodySmall?.copyWith(
                        color: colors.textTertiary,
                      ),
                    ),
                    trailing: TextButton(
                      // Discards the pending destination.
                      onPressed: () =>
                          Navigation.pushReplacement(AppRoutes.signIn),
                      child: Text(context.authText.signIn.cancel),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 24),
              for (final p in kDemoProfiles)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: FilledButton.icon(
                      // The router redirect continues to the pending destination.
                      onPressed: () =>
                          context.read<AuthBloc>().add(AuthSignInRequested(p)),
                      icon: const Icon(Icons.person_outline),
                      label: Text(
                        context.authText.signIn.continueAs(name: p.name),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
