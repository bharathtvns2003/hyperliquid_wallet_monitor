import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../bloc/auth/auth_bloc.dart';
import '../ui/alert_settings_screen.dart';
import '../ui/diagnostics_screen.dart';
import '../ui/inbox_screen.dart';
import '../ui/message_screen.dart';
import '../ui/sign_in_screen.dart';
import '../ui/wallet_screen.dart';
import '../ui/watchlist_screen.dart';
import 'destinations.dart';

/// Re-runs router redirects when the signed-in state flips.
class _AuthRefresh extends ChangeNotifier {
  _AuthRefresh(AuthBloc bloc) : _signedIn = bloc.state.isSignedIn {
    _sub = bloc.stream.listen((s) {
      if (s.isSignedIn != _signedIn) {
        _signedIn = s.isSignedIn;
        notifyListeners();
      }
    });
  }

  bool _signedIn;
  late final StreamSubscription<AuthState> _sub;

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}

GoRouter buildRouter(AuthBloc auth) {
  return GoRouter(
    initialLocation: '/',
    refreshListenable: _AuthRefresh(auth),
    redirect: (context, state) {
      final atSignIn = state.uri.path == '/sign-in';
      if (!auth.state.isSignedIn) {
        if (atSignIn) return null;
        // Keep the requested destination (validated) for after sign-in.
        final from = sanitizeInternalPath(state.uri.toString());
        if (from == null || from == '/') return '/sign-in';
        return Uri(
          path: '/sign-in',
          queryParameters: {'from': from},
        ).toString();
      }
      if (atSignIn) {
        return sanitizeInternalPath(state.uri.queryParameters['from']) ?? '/';
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/sign-in',
        builder: (context, state) => SignInScreen(
          pendingDestination: sanitizeInternalPath(
            state.uri.queryParameters['from'],
          ),
        ),
      ),
      GoRoute(
        path: '/link-error',
        builder: (context, state) => const MessageScreen(
          title: 'Link not recognised',
          message:
              'This link is not a valid wallet link. Wallet links look '
              'like walletdemo://wallets/0x… and must point to a configured '
              'wallet.',
        ),
      ),
      GoRoute(
        path: '/',
        builder: (context, state) => const WatchlistScreen(),
        routes: [
          GoRoute(
            path: 'alerts',
            builder: (context, state) => const InboxScreen(),
          ),
          GoRoute(
            path: 'diagnostics',
            builder: (context, state) => const DiagnosticsScreen(),
          ),
          GoRoute(
            path: 'wallets/:address',
            builder: (context, state) => WalletScreen(
              key: ValueKey('wallet-${state.pathParameters['address']}'),
              rawAddress: state.pathParameters['address'] ?? '',
            ),
            routes: [
              GoRoute(
                path: 'alert',
                builder: (context, state) => AlertSettingsScreen(
                  rawAddress: state.pathParameters['address'] ?? '',
                ),
              ),
            ],
          ),
        ],
      ),
    ],
    errorBuilder: (context, state) => const MessageScreen(
      title: 'Page not found',
      message: 'This page does not exist.',
    ),
  );
}
