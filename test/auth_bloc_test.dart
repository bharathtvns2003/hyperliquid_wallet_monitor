import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wallet_monitor/bloc/auth/auth_bloc.dart';
import 'package:wallet_monitor/config/wallets.dart';
import 'package:wallet_monitor/data/hyperliquid_api.dart';
import 'package:wallet_monitor/data/storage.dart';
import 'package:wallet_monitor/session/monitor_session.dart';

const addr = '0xf5d81a135f756ca16544e53c20fc20643ec3ad53';

/// A session that never opens a socket (start() is not called on it by the
/// test helpers below), with an API that fails fast.
class _OfflineSession extends MonitorSession {
  _OfflineSession(DemoProfile p, AppStorage storage, WalletRegistry registry)
    : super(
        profileId: p.id,
        registry: registry,
        storage: storage,
        api: HyperliquidApi(
          client: MockClient((_) async => http.Response('down', 500)),
        ),
      );

  int starts = 0;

  @override
  void start() => starts++;
}

Future<void> pump() => Future<void>.delayed(const Duration(milliseconds: 10));

void main() {
  late AppStorage storage;
  final registry = WalletRegistry.fromConfig([(label: 'T1', address: addr)]);
  final created = <_OfflineSession>[];

  AuthBloc build() => AuthBloc(
    storage: storage,
    registry: registry,
    sessionFactory: (p) {
      final s = _OfflineSession(p, storage, registry);
      created.add(s);
      return s;
    },
  );

  setUp(() async {
    created.clear();
    SharedPreferences.setMockInitialValues({});
    storage = await AppStorage.open();
  });

  test('starts signed out without a stored profile', () async {
    final auth = build();
    expect(auth.state.isSignedIn, isFalse);
    expect(created, isEmpty);
    await auth.close();
  });

  test('sign-in creates and starts a session; relaunch restores it', () async {
    final auth = build();
    auth.add(AuthSignInRequested(kDemoProfiles.first));
    await pump();
    expect(auth.state.isSignedIn, isTrue);
    expect(auth.state.profile, kDemoProfiles.first);
    expect(created.single.starts, 1);
    await auth.close();

    final relaunched = build();
    expect(
      relaunched.state.profile,
      kDemoProfiles.first,
      reason: 'restored synchronously for the first redirect',
    );
    expect(created.last.starts, 1);
    await relaunched.close();
  });

  test('switching profile closes the previous session', () async {
    final auth = build();
    auth.add(AuthSignInRequested(kDemoProfiles[0]));
    await pump();
    final first = created.single;
    auth.add(AuthSignInRequested(kDemoProfiles[1]));
    await pump();
    expect(first.isClosed, isTrue);
    expect(auth.state.profile, kDemoProfiles[1]);
    expect(identical(auth.state.session, created.last), isTrue);
    await auth.close();
  });

  test('sign-out clears the session and the stored profile', () async {
    final auth = build();
    auth.add(AuthSignInRequested(kDemoProfiles[0]));
    await pump();
    final session = created.single;
    auth.add(const AuthSignOutRequested(reason: 'bye'));
    await pump();
    expect(auth.state.isSignedIn, isFalse);
    expect(auth.state.signOutReason, 'bye');
    expect(session.isClosed, isTrue);
    expect(storage.getString(AppStorage.sessionKey), isNull);
    await auth.close();
  });
}
