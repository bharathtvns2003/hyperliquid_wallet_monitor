import 'dart:convert';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:wallet_monitor/app/routing/router.dart';
import 'package:wallet_monitor/app/session/bloc/session_bloc.dart';
import 'package:wallet_monitor/app/session/monitor_session.dart';
import 'package:wallet_monitor/app/theme/app_theme.dart';
import 'package:wallet_monitor/core/clock/clock_bloc.dart';
import 'package:wallet_monitor/core/config/wallet_registry.dart';
import 'package:wallet_monitor/core/routing/app_routes.dart';
import 'package:wallet_monitor/core/routing/navigation.dart';
import 'package:wallet_monitor/core/storage/app_storage.dart';
import 'package:wallet_monitor/features/auth/presentation/bloc/auth_bloc.dart';

import '../../helpers.dart';
import '../../widget_helpers.dart';

const addr = '0xf5d81a135f756ca16544e53c20fc20643ec3ad53';
const unknown = '0x0000000000000000000000000000000000000001';

// No socket, and the API fails fast, so pages render without a network.
class _OfflineSession extends MonitorSession {
  _OfflineSession(String profileId, AppStorage storage, WalletRegistry registry)
    : super(
        profileId: profileId,
        registry: registry,
        storage: storage,
        apiClient: fakeApiClient((_) => 500),
      );

  @override
  void start() {}
}

void main() {
  final registry = WalletRegistry.fromConfig([(label: 'Whale', address: addr)]);
  late AuthBloc auth;
  late SessionBloc sessions;
  late ClockBloc clock;
  late GoRouter router;
  late RouterAuthRefresh authRefresh;

  // Bloc and storage work runs on real async; let it finish, then let page
  // transitions run. Not pumpAndSettle: the wallet page's spinner never stops.
  Future<void> settle(WidgetTester tester) async {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }

  Future<void> boot(
    WidgetTester tester, {
    Map<String, Object> prefs = const {},
    String? initialLocation,
  }) async {
    late AppStorage storage;
    await tester.runAsync(() async {
      SharedPreferences.setMockInitialValues(Map<String, Object>.from(prefs));
      storage = await AppStorage.open();
      auth = AuthBloc(storage: storage);
      sessions = SessionBloc(
        auth: auth,
        create: (p) => _OfflineSession(p.id, storage, registry),
      );
    });
    clock = ClockBloc();
    authRefresh = RouterAuthRefresh(auth);
    router = buildRouter(
      auth,
      refreshListenable: authRefresh,
      initialLocation: initialLocation,
    );
    Navigation.attach(router);
    await tester.pumpWidget(
      testTexts.provide(
        child: RepositoryProvider.value(
          value: registry,
          child: MultiBlocProvider(
            providers: [
              BlocProvider.value(value: auth),
              BlocProvider.value(value: sessions),
              BlocProvider.value(value: clock),
            ],
            child: MaterialApp.router(
              theme: AppTheme.dark,
              routerConfig: router,
            ),
          ),
        ),
      ),
    );
    await settle(tester);
  }

  Future<void> signInAsFirstProfile(WidgetTester tester) async {
    await tester.tap(
      find.text(testTexts.auth.signIn.continueAs(name: 'Alice')),
    );
    await settle(tester);
  }

  Future<void> shutdown(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(() async {
      await sessions.close();
      await auth.close();
      await clock.close();
      // MonitorSession closes its blocs on a short timer after close().
      await Future<void>.delayed(const Duration(milliseconds: 600));
    });
    Navigation.detach();
    router.dispose();
    authRefresh.dispose();
  }

  String location() => router.routerDelegate.currentConfiguration.uri.path;

  testWidgets('a wallet link opened signed out continues after sign-in', (
    tester,
  ) async {
    await boot(tester);
    router.go('/wallets/$addr');
    await settle(tester);
    expect(location(), '/sign-in');
    expect(find.text(testTexts.auth.signIn.continueToLink), findsOneWidget);

    await signInAsFirstProfile(tester);
    expect(location(), '/wallets/$addr');
    expect(find.text('Whale'), findsOneWidget);
    await shutdown(tester);
  });

  testWidgets('cancelling sign-in discards the pending link', (tester) async {
    await boot(tester);
    router.go('/wallets/$addr');
    await settle(tester);
    await tester.tap(find.text(testTexts.auth.signIn.cancel));
    await settle(tester);
    expect(find.text(testTexts.auth.signIn.continueToLink), findsNothing);

    await signInAsFirstProfile(tester);
    expect(location(), '/');
    expect(find.text(testTexts.watchlist.title), findsOneWidget);
    await shutdown(tester);
  });

  testWidgets('an unknown wallet shows an error with a way back', (
    tester,
  ) async {
    await boot(tester);
    await signInAsFirstProfile(tester);
    router.go('/wallets/$unknown');
    await settle(tester);
    expect(find.text(testTexts.core.common.unknownWallet), findsOneWidget);

    await tester.tap(find.text(testTexts.core.common.backToWatchlist));
    await settle(tester);
    expect(location(), '/');
    await shutdown(tester);
  });

  testWidgets('a bad deep link shows the error page while signed out', (
    tester,
  ) async {
    await boot(tester);
    router.go('/link-error');
    await settle(tester);
    expect(location(), '/link-error');
    expect(
      find.text(testTexts.app.errors.linkNotRecognised.title),
      findsOneWidget,
    );
    expect(find.text(testTexts.auth.signIn.title), findsNothing);
    await shutdown(tester);
  });

  testWidgets('relaunch opens the last wallet when signed in', (tester) async {
    await boot(
      tester,
      prefs: {
        AppStorage.sessionKey: 'alice',
        AppStorage.lastPathKey: '/wallets/$addr',
      },
      initialLocation: '/wallets/$addr',
    );
    await settle(tester);
    expect(auth.state.isSignedIn, isTrue);
    expect(location(), '/wallets/$addr');
    expect(find.text('Whale'), findsOneWidget);
    await shutdown(tester);
  });

  testWidgets('signing out from a wallet returns to sign-in', (tester) async {
    await boot(tester);
    await signInAsFirstProfile(tester);
    router.go('/wallets/$addr');
    await settle(tester);
    auth.add(const AuthSignOutRequested(reason: SignOutReason.signedOut));
    await settle(tester);
    expect(location(), '/sign-in');
    expect(find.text('Whale'), findsNothing);
    await shutdown(tester);
  });

  testWidgets('signing out drops the screen the last profile was on', (
    tester,
  ) async {
    await boot(tester);
    await signInAsFirstProfile(tester);
    router.go('/wallets/$addr');
    await settle(tester);
    auth.add(const AuthSignOutRequested(reason: SignOutReason.signedOut));
    await settle(tester);
    expect(
      router.routerDelegate.currentConfiguration.uri.toString(),
      '/sign-in',
    );

    await signInAsFirstProfile(tester);
    expect(location(), '/');
    await shutdown(tester);
  });

  testWidgets('the top path follows pushed screens', (tester) async {
    await boot(tester);
    await signInAsFirstProfile(tester);
    router.push('/wallets/$addr');
    await settle(tester);
    expect(Navigation.currentPath, '/wallets/$addr');
    router.pop();
    await settle(tester);
    expect(Navigation.currentPath, '/');
    await shutdown(tester);
  });

  testWidgets('diagnostics loads on first visit', (tester) async {
    await boot(tester);
    await signInAsFirstProfile(tester);
    router.push('/diagnostics');
    await settle(tester);
    await settle(tester);
    expect(find.text(testTexts.diagnostics.title), findsOneWidget);
    await shutdown(tester);
  });

  testWidgets('opening a wallet from the inbox does not stack copies', (
    tester,
  ) async {
    await boot(tester);
    await signInAsFirstProfile(tester);
    Navigation.push(AppRoutes.wallet(addr));
    await settle(tester);
    for (var i = 0; i < 3; i++) {
      Navigation.push(AppRoutes.alerts);
      await settle(tester);
      Navigation.open(AppRoutes.wallet(addr));
      await settle(tester);
      expect(Navigation.currentPath, AppRoutes.wallet(addr));
    }

    router.pop();
    await settle(tester);
    expect(Navigation.currentPath, AppRoutes.home);
    expect(router.canPop(), isFalse);
    await shutdown(tester);
  });

  testWidgets('opening an inbox alert goes to its wallet', (tester) async {
    final alert = {
      'id': '$addr|1:1',
      'address': addr,
      'label': 'Whale',
      'coin': 'BTC',
      'side': 'B',
      'px': '100000',
      'sz': '1',
      'notional': 100000.0,
      'threshold': 50000.0,
      'fillTime': 1796900000000,
      'createdAt': 1796900000500,
      'read': false,
    };
    await boot(
      tester,
      prefs: {
        AppStorage.sessionKey: 'alice',
        AppStorage.inboxKey('alice'): jsonEncode([alert]),
      },
    );
    Navigation.push(AppRoutes.alerts);
    await settle(tester);
    expect(find.byIcon(Icons.notifications_active), findsOneWidget);

    await tester.tap(find.byIcon(Icons.notifications_active));
    await settle(tester);
    expect(Navigation.currentPath, AppRoutes.wallet(addr));
    expect(sessions.state.session!.alerts.state.unreadCount, 0);

    // Back returns to the inbox it was opened from.
    router.pop();
    await settle(tester);
    expect(Navigation.currentPath, AppRoutes.alerts);
    await shutdown(tester);
  });
}
