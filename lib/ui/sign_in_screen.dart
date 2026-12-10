import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../bloc/auth/auth_bloc.dart';

class SignInScreen extends StatelessWidget {
  const SignInScreen({super.key, this.pendingDestination});

  /// Validated internal path to continue to after sign-in (from a link).
  final String? pendingDestination;

  @override
  Widget build(BuildContext context) {
    final reason = context.select((AuthBloc b) => b.state.signOutReason);
    final pending = pendingDestination;
    return Scaffold(
      appBar: AppBar(title: const Text('Sign in')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Text(
              'Hyperliquid Wallet Monitor',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            const Text(
              'Choose a local demo profile. Each profile keeps its '
              'own alert rules, inbox and alert checkpoints.',
            ),
            if (reason != null) ...[
              const SizedBox(height: 16),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.info_outline),
                  title: Text(reason),
                ),
              ),
            ],
            if (pending != null) ...[
              const SizedBox(height: 16),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.link),
                  title: const Text('Sign in to continue to the linked page'),
                  subtitle: Text(pending),
                  trailing: TextButton(
                    // Discards the pending destination.
                    onPressed: () => context.go('/sign-in'),
                    child: const Text('Cancel'),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 16),
            for (final p in kDemoProfiles)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: FilledButton.tonalIcon(
                  // The router redirect continues to the pending destination.
                  onPressed: () =>
                      context.read<AuthBloc>().add(AuthSignInRequested(p)),
                  icon: const Icon(Icons.person_outline),
                  label: Text('Continue as ${p.name}'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
