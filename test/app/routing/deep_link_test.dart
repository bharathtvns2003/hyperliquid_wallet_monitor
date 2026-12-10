import 'dart:async';
import 'dart:io';

import 'package:app_links_platform_interface/app_links_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:wallet_monitor/app/app.dart';
import 'package:wallet_monitor/app/session/bloc/session_bloc.dart';
import 'package:wallet_monitor/app/session/monitor_session.dart';
import 'package:wallet_monitor/core/config/wallet_registry.dart';
import 'package:wallet_monitor/core/routing/app_routes.dart';
import 'package:wallet_monitor/core/routing/navigation.dart';
import 'package:wallet_monitor/core/storage/app_storage.dart';
import 'package:wallet_monitor/features/auth/presentation/bloc/auth_bloc.dart';

import '../../helpers.dart';
import '../../widget_helpers.dart';

// End-to-end deep-link tests: links enter through the app_links platform
// stream, exactly as the OS delivers them, into the real WalletMonitorApp.

const trader1 = '0xf5d81a135f756ca16544e53c20fc20643ec3ad53';
const trader2 = '0xc926ddba8b7617dbc65712f20cf8e1b58b8598d3';
const notWatched = '0x1111111111111111111111111111111111111111';

/// Stands in for the native side of app_links. [initialLink] is what the OS
/// launched the app with (cold start); [send] is a link arriving later.
/// One stream for the whole file: the AppLinks singleton holds on to the
/// first stream it gets and listens to it again for every app instance.
class _FakeAppLinks extends AppLinksPlatform {
  Uri? initialLink;
  late final StreamController<Uri> _links = StreamController<Uri>.broadcast(
    onListen: () {
      final link = initialLink;
      initialLink = null;
      if (link != null) scheduleMicrotask(() => _links.add(link));
    },
  );

  void reset() => initialLink = null;

  void send(String link) => _links.add(Uri.parse(link));

  @override
  Stream<Uri> get uriLinkStream => _links.stream;

  @override
  Stream<String> get stringLinkStream => _links.stream.map((u) => u.toString());
}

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
  final links = _FakeAppLinks();
  AppLinksPlatform.instance = links;

  final registry = WalletRegistry.fromConfig([
    (label: 'Trader 1', address: trader1),
    (label: 'Trader 2', address: trader2),
  ]);
  late AuthBloc auth;
  late SessionBloc sessions;
  late AppStorage storage;

  setUp(links.reset);

  Future<void> settle(WidgetTester tester) async {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }

  /// Launches the app. [signedIn] restores a saved profile, like a relaunch.
  Future<void> launch(
    WidgetTester tester, {
    bool signedIn = true,
    String? coldStartLink,
  }) async {
    links.initialLink = coldStartLink == null ? null : Uri.parse(coldStartLink);
    await tester.runAsync(() async {
      SharedPreferences.setMockInitialValues({
        if (signedIn) AppStorage.sessionKey: 'alice',
      });
      storage = await AppStorage.open();
      auth = AuthBloc(storage: storage);
      sessions = SessionBloc(
        auth: auth,
        create: (p) => _OfflineSession(p.id, storage, registry),
      );
    });
    await tester.pumpWidget(
      WalletMonitorApp(
        auth: auth,
        sessions: sessions,
        registry: registry,
        storage: storage,
        texts: testTexts,
      ),
    );
    await settle(tester);
    await settle(tester);
  }

  Future<void> shutdown(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(() async {
      await sessions.close();
      await auth.close();
      await Future<void>.delayed(const Duration(milliseconds: 600));
    });
  }

  Future<void> deliver(WidgetTester tester, String link) async {
    links.send(link);
    await settle(tester);
  }

  Future<void> go(WidgetTester tester, String path) async {
    Navigation.push(path);
    await settle(tester);
  }

  Future<void> back(WidgetTester tester) async {
    Navigation.pop();
    await settle(tester);
  }

  Future<void> signIn(WidgetTester tester) async {
    await tester.tap(
      find.text(testTexts.auth.signIn.continueAs(name: 'Alice')),
    );
    await settle(tester);
  }

  Future<void> background(WidgetTester tester) async {
    for (final s in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(s);
      await tester.pump();
    }
  }

  Future<void> foreground(WidgetTester tester) async {
    for (final s in [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(s);
      await tester.pump();
    }
    await settle(tester);
  }

  String here() => Navigation.currentPath;
  Finder linkErrorPage() =>
      find.text(testTexts.app.errors.linkNotRecognised.title);
  Finder signInForLink() => find.text(testTexts.auth.signIn.continueToLink);

  group('link variants (signed in, from the watchlist)', () {
    final cases = <String, (String path, String? text)>{
      'walletdemo://wallets/$trader1': ('/wallets/$trader1', 'Trader 1'),
      'walletdemo://wallets/$trader2': ('/wallets/$trader2', 'Trader 2'),
      'walletdemo:///wallets/$trader1': ('/wallets/$trader1', 'Trader 1'),
      'walletdemo://wallets/${trader1.toUpperCase()}': (
        '/wallets/$trader1',
        'Trader 1',
      ),
      'walletdemo://wallets/$notWatched': (
        '/wallets/$notWatched',
        testTexts.core.common.unknownWallet,
      ),
      'walletdemo://wallets/0x123': (
        '/wallets/0x123',
        testTexts.trades.wallet.invalidTitle,
      ),
      'walletdemo://nope': (AppRoutes.linkError, null),
      'walletdemo://wallets': (AppRoutes.linkError, null),
      'walletdemo://wallets/': (AppRoutes.linkError, null),
      'walletdemo://wallets/$trader1/alert': (AppRoutes.linkError, null),
      'walletdemo://evil.com/wallets/$trader1': (AppRoutes.linkError, null),
      'walletdemo://wallets/%3Cscript%3E': (AppRoutes.linkError, null),
      'walletdemo://wallets/$trader1?user=bob': (
        '/wallets/$trader1',
        'Trader 1',
      ),
    };

    for (final MapEntry(key: link, value: (path, text)) in cases.entries) {
      testWidgets(link, (tester) async {
        await launch(tester);
        await deliver(tester, link);
        expect(here(), path);
        expect(text == null ? linkErrorPage() : find.text(text), findsWidgets);
        // A link never switches the profile.
        expect(auth.state.profile?.id, 'alice');
        await back(tester);
        expect(here(), AppRoutes.home);
        await shutdown(tester);
      });
    }
  });

  group('app state when the link arrives', () {
    testWidgets('closed: cold start opens the wallet, Back -> watchlist', (
      tester,
    ) async {
      await launch(tester, coldStartLink: 'walletdemo://wallets/$trader1');
      expect(here(), '/wallets/$trader1');
      expect(find.text('Trader 1'), findsWidgets);
      await back(tester);
      expect(here(), AppRoutes.home);
      await shutdown(tester);
    });

    testWidgets('closed: cold start with a bad link shows the error page', (
      tester,
    ) async {
      await launch(tester, coldStartLink: 'walletdemo://nope');
      expect(here(), AppRoutes.linkError);
      expect(linkErrorPage(), findsOneWidget);
      await back(tester);
      expect(here(), AppRoutes.home);
      await shutdown(tester);
    });

    testWidgets('backgrounded on the inbox: Back returns to the inbox', (
      tester,
    ) async {
      await launch(tester);
      await go(tester, AppRoutes.alerts);
      await background(tester);
      links.send('walletdemo://wallets/$trader1');
      await foreground(tester);
      expect(here(), '/wallets/$trader1');
      await back(tester);
      expect(here(), AppRoutes.alerts);
      await shutdown(tester);
    });

    testWidgets('open on another wallet: Back returns to that wallet', (
      tester,
    ) async {
      await launch(tester);
      await go(tester, AppRoutes.wallet(trader2));
      await deliver(tester, 'walletdemo://wallets/$trader1');
      expect(here(), '/wallets/$trader1');
      await back(tester);
      expect(here(), '/wallets/$trader2');
      await shutdown(tester);
    });

    testWidgets('already on the same wallet: nothing is stacked', (
      tester,
    ) async {
      await launch(tester);
      await go(tester, AppRoutes.wallet(trader1));
      await deliver(tester, 'walletdemo://wallets/$trader1');
      await deliver(tester, 'walletdemo://wallets/$trader1');
      expect(here(), '/wallets/$trader1');
      await back(tester);
      expect(here(), AppRoutes.home);
      await shutdown(tester);
    });

    testWidgets('bad link while on a wallet: Back returns to it', (
      tester,
    ) async {
      await launch(tester);
      await go(tester, AppRoutes.wallet(trader2));
      await deliver(tester, 'walletdemo://nope');
      expect(linkErrorPage(), findsOneWidget);
      await back(tester);
      expect(here(), '/wallets/$trader2');
      await shutdown(tester);
    });

    testWidgets('error pages offer a way back to the watchlist', (
      tester,
    ) async {
      await launch(tester);
      for (final link in [
        'walletdemo://nope',
        'walletdemo://wallets/$notWatched',
      ]) {
        await deliver(tester, link);
        await tester.tap(find.text(testTexts.core.common.backToWatchlist));
        await settle(tester);
        expect(here(), AppRoutes.home, reason: link);
      }
      await shutdown(tester);
    });
  });

  group('signed out', () {
    testWidgets('a wallet link waits for sign-in, then continues', (
      tester,
    ) async {
      await launch(tester, signedIn: false);
      await deliver(tester, 'walletdemo://wallets/$trader1');
      expect(here(), AppRoutes.signIn);
      expect(signInForLink(), findsOneWidget);
      await signIn(tester);
      expect(here(), '/wallets/$trader1');
      expect(find.text('Trader 1'), findsWidgets);
      await shutdown(tester);
    });

    testWidgets('cold start signed out keeps the link through sign-in', (
      tester,
    ) async {
      await launch(
        tester,
        signedIn: false,
        coldStartLink: 'walletdemo://wallets/$trader1',
      );
      expect(signInForLink(), findsOneWidget);
      await signIn(tester);
      expect(here(), '/wallets/$trader1');
      await shutdown(tester);
    });

    testWidgets('cancelling sign-in discards the link', (tester) async {
      await launch(tester, signedIn: false);
      await deliver(tester, 'walletdemo://wallets/$trader1');
      await tester.tap(find.text(testTexts.auth.signIn.cancel));
      await settle(tester);
      expect(signInForLink(), findsNothing);
      await signIn(tester);
      expect(here(), AppRoutes.home);
      await shutdown(tester);
    });

    testWidgets('a bad link shows the error page without sign-in', (
      tester,
    ) async {
      await launch(tester, signedIn: false);
      await deliver(tester, 'walletdemo://nope');
      expect(here(), AppRoutes.linkError);
      expect(linkErrorPage(), findsOneWidget);
      expect(find.text(testTexts.auth.signIn.title), findsNothing);
      await shutdown(tester);
    });

    testWidgets('a link cannot pick the profile', (tester) async {
      await launch(tester, signedIn: false);
      await deliver(tester, 'walletdemo://wallets/$trader1?user=bob');
      expect(auth.state.isSignedIn, isFalse);
      expect(signInForLink(), findsOneWidget);
      await shutdown(tester);
    });
  });

  group('process death', () {
    testWidgets('the linked wallet is saved for relaunch', (tester) async {
      await launch(tester);
      await deliver(tester, 'walletdemo://wallets/$trader1');
      expect(storage.getString(AppStorage.lastPathKey), '/wallets/$trader1');
      await shutdown(tester);
    });

    testWidgets('the link error page is never saved for relaunch', (
      tester,
    ) async {
      await launch(tester);
      await go(tester, AppRoutes.wallet(trader2));
      await deliver(tester, 'walletdemo://nope');
      expect(here(), AppRoutes.linkError);
      expect(storage.getString(AppStorage.lastPathKey), '/wallets/$trader2');
      await shutdown(tester);
    });
  });

  group('native registration', () {
    test('Android hands every walletdemo:// link to the app', () {
      final manifest = File('android/app/src/main/AndroidManifest.xml')
          .readAsStringSync();
      expect(manifest, contains('android:scheme="walletdemo"'));
      expect(manifest, contains('android.intent.action.VIEW'));
      expect(manifest, contains('android.intent.category.BROWSABLE'));
      expect(
        manifest,
        contains(
          '<meta-data android:name="flutter_deeplinking_enabled" '
          'android:value="false"/>',
        ),
      );
    });

    test('iOS registers the walletdemo scheme', () {
      final plist = File('ios/Runner/Info.plist').readAsStringSync();
      expect(
        RegExp(
          r'<key>CFBundleURLSchemes</key>\s*<array>\s*<string>walletdemo</string>',
        ).hasMatch(plist),
        isTrue,
      );
      expect(
        RegExp(r'<key>FlutterDeepLinkingEnabled</key>\s*<false/>')
            .hasMatch(plist),
        isTrue,
      );
    });
  });
}
