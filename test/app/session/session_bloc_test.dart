import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:wallet_monitor/app/session/bloc/session_bloc.dart';
import 'package:wallet_monitor/app/session/monitor_session.dart';
import 'package:wallet_monitor/core/config/wallet_registry.dart';
import 'package:wallet_monitor/core/hyperliquid/hyperliquid_socket.dart';
import 'package:wallet_monitor/core/hyperliquid/models/fill_model.dart';
import 'package:wallet_monitor/core/storage/app_storage.dart';
import 'package:wallet_monitor/features/auth/config/demo_profiles.dart';
import 'package:wallet_monitor/features/auth/presentation/bloc/auth_bloc.dart';

import '../../helpers.dart';

const addr = '0xf5d81a135f756ca16544e53c20fc20643ec3ad53';

// Never opens a socket, and the API fails fast.
class _OfflineSession extends MonitorSession {
  _OfflineSession(DemoProfile p, AppStorage storage, WalletRegistry registry)
    : super(
        profileId: p.id,
        registry: registry,
        storage: storage,
        apiClient: fakeApiClient((_) => 500),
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

  SessionBloc build(AuthBloc auth) => SessionBloc(
    auth: auth,
    create: (p) {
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

  test('no session while signed out', () async {
    final auth = AuthBloc(storage: storage);
    final sessions = build(auth);
    expect(sessions.state.session, isNull);
    expect(created, isEmpty);
    await sessions.close();
    await auth.close();
  });

  test(
    'sign-in starts a session; relaunch restores it synchronously',
    () async {
      final auth = AuthBloc(storage: storage);
      final sessions = build(auth);
      auth.add(AuthSignInRequested(kDemoProfiles.first));
      await pump();
      expect(sessions.state.session, same(created.single));
      expect(created.single.starts, 1);
      await sessions.close();
      await auth.close();
      expect(created.single.isClosed, isTrue);

      final relaunchedAuth = AuthBloc(storage: storage);
      final relaunched = build(relaunchedAuth);
      expect(relaunched.state.session, same(created.last));
      expect(created.last.profileId, kDemoProfiles.first.id);
      expect(created.last.starts, 1);
      await relaunched.close();
      await relaunchedAuth.close();
    },
  );

  test('switching profile closes the previous session', () async {
    final auth = AuthBloc(storage: storage);
    final sessions = build(auth);
    auth.add(AuthSignInRequested(kDemoProfiles[0]));
    await pump();
    final first = created.single;
    auth.add(AuthSignInRequested(kDemoProfiles[1]));
    await pump();
    expect(first.isClosed, isTrue);
    expect(created.length, 2);
    expect(sessions.state.session, same(created.last));
    expect(sessions.state.session!.profileId, kDemoProfiles[1].id);
    await sessions.close();
    await auth.close();
  });

  test('sign-out closes the session', () async {
    final auth = AuthBloc(storage: storage);
    final sessions = build(auth);
    auth.add(AuthSignInRequested(kDemoProfiles[0]));
    await pump();
    final session = created.single;
    auth.add(const AuthSignOutRequested(reason: SignOutReason.reset));
    await pump();
    expect(sessions.state.session, isNull);
    expect(session.isClosed, isTrue);
    await sessions.close();
    await auth.close();
  });

  test('sign-out pauses the session before the close event runs', () async {
    late MonitorSession session;
    final auth = AuthBloc(storage: storage);
    final sessions = SessionBloc(
      auth: auth,
      create: (p) {
        session = MonitorSession(
          profileId: p.id,
          registry: registry,
          storage: storage,
          apiClient: fakeApiClient((_) => 500),
          socket: HyperliquidSocket(
            users: [addr],
            connect: (_) => throw StateError('offline'),
          ),
        );
        return session;
      },
    );
    auth.add(AuthSignInRequested(kDemoProfiles[0]));
    await pump();
    expect(session.isForeground, isTrue);
    auth.add(const AuthSignOutRequested(reason: SignOutReason.reset));
    // Wait until auth has emitted signed-out. SessionBloc pauses in that
    // same notification, before the queued profile-change close runs.
    await auth.stream.firstWhere((s) => !s.isSignedIn);
    expect(session.isForeground, isFalse);
    await pump();
    expect(sessions.state.session, isNull);
    await sessions.close();
    await auth.close();
  });

  test('SessionPaused and SessionResumed toggle foreground work', () async {
    late MonitorSession session;
    final auth = AuthBloc(storage: storage);
    final sessions = SessionBloc(
      auth: auth,
      create: (p) {
        session = MonitorSession(
          profileId: p.id,
          registry: registry,
          storage: storage,
          apiClient: fakeApiClient((_) => 500),
          socket: HyperliquidSocket(
            users: [addr],
            connect: (_) => throw StateError('offline'),
          ),
        );
        return session;
      },
    );
    auth.add(AuthSignInRequested(kDemoProfiles[0]));
    await pump();
    expect(session.isForeground, isTrue);

    sessions.add(const SessionPaused());
    await pump();
    expect(session.isForeground, isFalse);

    sessions.add(const SessionResumed());
    await pump();
    expect(session.isForeground, isTrue);

    await sessions.close();
    await auth.close();
  });

  test('pause writes a pending checkpoint before it returns', () async {
    final session = MonitorSession(
      profileId: kDemoProfiles.first.id,
      registry: registry,
      storage: storage,
      apiClient: fakeApiClient((_) => 500),
      socket: HyperliquidSocket(
        users: [addr],
        connect: (_) => throw StateError('offline'),
      ),
    );
    session.start();
    final fill = FillModel.fromJson(rawFill(time: 5, tid: 5));
    session.alertsRepository.checkpoint(addr).advance(fill!);
    session.alertsRepository.checkpointMoved(addr);
    await session.pause();
    final stored = storage.readJson(
      AppStorage.checkpointKey(kDemoProfiles.first.id, addr),
    );
    expect(stored, isA<Map<Object?, Object?>>());
    expect((stored! as Map)['t'], 5);
    await session.close();
  });
}
