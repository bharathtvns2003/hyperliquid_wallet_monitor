import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:wallet_monitor/core/storage/app_storage.dart';
import 'package:wallet_monitor/core/utils/event_transformers.dart';
import 'package:wallet_monitor/features/auth/domain/entities/demo_profile.dart';
import 'package:wallet_monitor/features/auth/domain/entities/sign_out_reason.dart';

export 'package:wallet_monitor/features/auth/domain/entities/demo_profile.dart';
export 'package:wallet_monitor/features/auth/domain/entities/sign_out_reason.dart';

part 'auth_event.dart';
part 'auth_state.dart';

// Who is signed in, persisted across launches. The app builds a session
// for each profile it sees here.
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc({required this._storage}) : super(_restore(_storage)) {
    // droppable: ignore double-taps while storage write is in flight.
    on<AuthSignInRequested>(_onSignIn, transformer: droppable());
    on<AuthSignOutRequested>(_onSignOut, transformer: droppable());
  }

  final AppStorage _storage;

  // Sync on purpose. The first frame and the router's first redirect need it.
  static AuthState _restore(AppStorage storage) =>
      AuthState(profile: profileById(storage.getString(AppStorage.sessionKey)));

  Future<void> _onSignIn(
    AuthSignInRequested event,
    Emitter<AuthState> emit,
  ) async {
    // Signed out for a moment, so the previous profile's screens go away
    // before its session closes.
    emit(const AuthState());
    await _storage.setString(AppStorage.sessionKey, event.profile.id);
    emit(AuthState(profile: event.profile));
  }

  Future<void> _onSignOut(
    AuthSignOutRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthState(signOutReason: event.reason));
    await _storage.remove(AppStorage.sessionKey);
    await _storage.remove(AppStorage.lastPathKey);
  }
}
