part of 'session_bloc.dart';

sealed class SessionEvent extends Equatable {
  const SessionEvent();

  @override
  List<Object?> get props => [];
}

// App went to the background.
final class SessionPaused extends SessionEvent {
  const SessionPaused();
}

final class SessionResumed extends SessionEvent {
  const SessionResumed();
}

// AuthBloc signed someone in or out.
final class _SessionProfileChanged extends SessionEvent {
  const _SessionProfileChanged(this.profile);
  final DemoProfile? profile;

  @override
  List<Object?> get props => [profile];
}
