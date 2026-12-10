import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../config/wallets.dart';
import '../../data/storage.dart';
import '../../session/monitor_session.dart';

part 'auth_event.dart';
part 'auth_state.dart';

typedef SessionFactory = MonitorSession Function(DemoProfile profile);

/// Demo sign-in. Each sign-in creates a fresh [MonitorSession]; signing out
/// or switching profile closes the previous one, which stops its socket,
/// timers and in-flight requests.
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc({
    required AppStorage storage,
    required WalletRegistry registry,
    Connectivity? connectivity,
    SessionFactory? sessionFactory,
  }) : this._(
         storage,
         sessionFactory ??
             ((p) => MonitorSession(
               profileId: p.id,
               registry: registry,
               storage: storage,
               connectivity: connectivity,
             )),
       );

  AuthBloc._(this._storage, this._createSession)
    : super(_restore(_storage, _createSession)) {
    on<AuthSignInRequested>(_onSignIn);
    on<AuthSignOutRequested>(_onSignOut);
  }

  final AppStorage _storage;
  final SessionFactory _createSession;

  /// Restores the last profile synchronously so the first frame (and the
  /// router's first redirect) already knows whether a user is signed in.
  static AuthState _restore(AppStorage storage, SessionFactory create) {
    final profile = profileById(storage.getString(AppStorage.sessionKey));
    if (profile == null) return const AuthState();
    return AuthState(profile: profile, session: create(profile)..start());
  }

  MonitorSession _startSession(DemoProfile profile) =>
      _createSession(profile)..start();

  Future<void> _onSignIn(
    AuthSignInRequested event,
    Emitter<AuthState> emit,
  ) async {
    final old = state.session;
    // Tear down the previous profile's screens before its blocs close.
    emit(const AuthState());
    await old?.close();
    await _storage.setString(AppStorage.sessionKey, event.profile.id);
    emit(
      AuthState(profile: event.profile, session: _startSession(event.profile)),
    );
  }

  Future<void> _onSignOut(
    AuthSignOutRequested event,
    Emitter<AuthState> emit,
  ) async {
    final old = state.session;
    emit(AuthState(signOutReason: event.reason));
    await _storage.remove(AppStorage.sessionKey);
    await old?.close();
  }

  @override
  Future<void> close() async {
    await state.session?.close();
    return super.close();
  }
}
