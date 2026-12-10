import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:wallet_monitor/app/session/monitor_session.dart';
import 'package:wallet_monitor/app/session/session_factory.dart';
import 'package:wallet_monitor/core/utils/event_transformers.dart';
import 'package:wallet_monitor/features/auth/presentation/bloc/auth_bloc.dart';

part 'session_event.dart';
part 'session_state.dart';

// The running session for whoever AuthBloc says is signed in. Each sign-in
// gets a new session; sign-out or a profile switch closes the old one.
class SessionBloc extends Bloc<SessionEvent, SessionState> {
  SessionBloc({required AuthBloc auth, required this._create})
    : _profileId = auth.state.profile?.id,
      // Built synchronously so a restored profile has a session on frame one.
      super(SessionState(session: _startFor(auth.state.profile, _create))) {
    on<_SessionProfileChanged>(_onProfileChanged, transformer: sequential());
    on<SessionPaused>((_, _) async {
      await state.session?.pause();
    });
    on<SessionResumed>((_, _) => state.session?.resume());
    _authSub = auth.stream.listen(_onAuth);
  }

  final SessionFactory _create;
  late final StreamSubscription<AuthState> _authSub;
  String? _profileId;

  static MonitorSession? _startFor(DemoProfile? p, SessionFactory create) =>
      p == null ? null : (create(p)..start());

  void _onAuth(AuthState s) {
    final id = s.profile?.id;
    if (id == _profileId) return;
    // Stop the socket before the queued close runs, so the sign-in screen
    // cannot receive live fills/alerts from the previous profile.
    final leaving = state.session;
    if (leaving != null && !leaving.isClosed) {
      unawaited(leaving.pause());
    }
    _profileId = id;
    add(_SessionProfileChanged(s.profile));
  }

  Future<void> _onProfileChanged(
    _SessionProfileChanged event,
    Emitter<SessionState> emit,
  ) async {
    final old = state.session;
    if (old != null) {
      // Screens drop the old session before it closes.
      emit(const SessionState());
      await old.close();
    }
    final profile = event.profile;
    // A newer change is already queued; let that one start its session.
    if (profile == null || profile.id != _profileId) return;
    emit(SessionState(session: _startFor(profile, _create)));
  }

  @override
  Future<void> close() async {
    await _authSub.cancel();
    await super.close();
    await state.session?.close();
  }
}
