import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:wallet_monitor/app/config/app_text.dart';
import 'package:wallet_monitor/app/routing/deferred_diagnostics_page.dart';
import 'package:wallet_monitor/app/routing/destinations.dart';
import 'package:wallet_monitor/app/session/session_gate.dart';
import 'package:wallet_monitor/core/routing/app_routes.dart';
import 'package:wallet_monitor/core/widgets/message_page.dart';
import 'package:wallet_monitor/features/alerts/presentation/pages/alert_settings_page.dart';
import 'package:wallet_monitor/features/alerts/presentation/pages/inbox_page.dart';
import 'package:wallet_monitor/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:wallet_monitor/features/auth/presentation/pages/sign_in_page.dart';
import 'package:wallet_monitor/features/trades/presentation/pages/wallet_page.dart';
import 'package:wallet_monitor/features/watchlist/presentation/pages/watchlist_page.dart';

// GoRouter refreshListenable. Only fires when signed-in flips.
// The app owns this and disposes it with the router.
class RouterAuthRefresh extends ChangeNotifier {
  RouterAuthRefresh(AuthBloc bloc) : _signedIn = bloc.state.isSignedIn {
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

GoRouter buildRouter(
  AuthBloc auth, {
  required Listenable refreshListenable,
  String? initialLocation,
}) {
  var wasSignedIn = auth.state.isSignedIn;
  return GoRouter(
    initialLocation: initialLocation ?? AppRoutes.home,
    refreshListenable: refreshListenable,
    redirect: (context, state) {
      final signedIn = auth.state.isSignedIn;
      final justSignedOut = wasSignedIn && !signedIn;
      wasSignedIn = signedIn;
      // Don't carry the previous profile's screen into ?from=.
      if (justSignedOut) return AppRoutes.signIn;
      return authRedirect(signedIn: signedIn, uri: state.uri);
    },
    routes: [
      GoRoute(
        path: AppRoutes.signIn,
        builder: (context, state) => SignInPage(
          pendingDestination: sanitizeInternalPath(
            state.uri.queryParameters['from'],
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.linkError,
        builder: (context, state) => MessagePage(
          title: context.appText.errors.linkNotRecognised.title,
          message: context.appText.errors.linkNotRecognised.message,
        ),
      ),
      GoRoute(
        path: AppRoutes.home,
        builder: (context, state) => const SessionGate(child: WatchlistPage()),
        routes: [
          GoRoute(
            path: AppRoutes.alertsSegment,
            builder: (context, state) => const SessionGate(child: InboxPage()),
          ),
          GoRoute(
            path: AppRoutes.diagnosticsSegment,
            builder: (context, state) =>
                const SessionGate(child: DeferredDiagnosticsPage()),
          ),
          GoRoute(
            path: AppRoutes.walletPath,
            builder: (context, state) => SessionGate(
              child: WalletPage(
                key: ValueKey('wallet-${state.pathParameters['address']}'),
                rawAddress: state.pathParameters['address'] ?? '',
              ),
            ),
            routes: [
              GoRoute(
                path: AppRoutes.alertSegment,
                builder: (context, state) => SessionGate(
                  child: AlertSettingsPage(
                    rawAddress: state.pathParameters['address'] ?? '',
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    ],
    errorBuilder: (context, state) => MessagePage(
      title: context.appText.errors.pageNotFound.title,
      message: context.appText.errors.pageNotFound.message,
    ),
  );
}
