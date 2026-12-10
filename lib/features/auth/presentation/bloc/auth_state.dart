part of 'auth_bloc.dart';

class AuthState extends Equatable {
  const AuthState({this.profile, this.signOutReason});

  final DemoProfile? profile;
  final SignOutReason? signOutReason;

  bool get isSignedIn => profile != null;

  @override
  List<Object?> get props => [profile, signOutReason];
}
