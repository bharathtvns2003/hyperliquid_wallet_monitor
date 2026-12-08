part of 'auth_bloc.dart';

sealed class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object?> get props => [];
}

final class AuthSignInRequested extends AuthEvent {
  const AuthSignInRequested(this.profile);
  final DemoProfile profile;

  @override
  List<Object?> get props => [profile];
}

/// Sign out or reset the session. [reason] is shown on the sign-in screen.
final class AuthSignOutRequested extends AuthEvent {
  const AuthSignOutRequested({this.reason});
  final String? reason;

  @override
  List<Object?> get props => [reason];
}
