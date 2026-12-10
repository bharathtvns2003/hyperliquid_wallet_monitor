import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:wallet_monitor/core/storage/app_storage.dart';
import 'package:wallet_monitor/features/auth/config/demo_profiles.dart';
import 'package:wallet_monitor/features/auth/presentation/bloc/auth_bloc.dart';

Future<void> pump() => Future<void>.delayed(const Duration(milliseconds: 10));

void main() {
  late AppStorage storage;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    storage = await AppStorage.open();
  });

  test('starts signed out without a stored profile', () async {
    final auth = AuthBloc(storage: storage);
    expect(auth.state.isSignedIn, isFalse);
    await auth.close();
  });

  test('sign-in persists the profile; relaunch restores it', () async {
    final auth = AuthBloc(storage: storage);
    auth.add(AuthSignInRequested(kDemoProfiles.first));
    await pump();
    expect(auth.state.profile, kDemoProfiles.first);
    await auth.close();

    final relaunched = AuthBloc(storage: storage);
    expect(
      relaunched.state.profile,
      kDemoProfiles.first,
      reason: 'restored synchronously for the first redirect',
    );
    await relaunched.close();
  });

  test('switching profile passes through signed-out', () async {
    final auth = AuthBloc(storage: storage);
    auth.add(AuthSignInRequested(kDemoProfiles[0]));
    await pump();
    final seen = <AuthState>[];
    final sub = auth.stream.listen(seen.add);
    auth.add(AuthSignInRequested(kDemoProfiles[1]));
    await pump();
    await sub.cancel();
    expect(seen.map((s) => s.profile), [null, kDemoProfiles[1]]);
    await auth.close();
  });

  test('sign-out clears the stored profile and keeps the reason', () async {
    final auth = AuthBloc(storage: storage);
    auth.add(AuthSignInRequested(kDemoProfiles[0]));
    await pump();
    auth.add(const AuthSignOutRequested(reason: SignOutReason.reset));
    await pump();
    expect(auth.state.isSignedIn, isFalse);
    expect(auth.state.signOutReason, SignOutReason.reset);
    expect(storage.getString(AppStorage.sessionKey), isNull);
    await auth.close();
  });

  test('sign-out clears the restored route path', () async {
    final auth = AuthBloc(storage: storage);
    auth.add(AuthSignInRequested(kDemoProfiles[0]));
    await pump();
    await storage.setString(AppStorage.lastPathKey, '/wallets/0xabc');
    auth.add(const AuthSignOutRequested(reason: SignOutReason.signedOut));
    await pump();
    expect(storage.getString(AppStorage.lastPathKey), isNull);
    await auth.close();
  });
}
