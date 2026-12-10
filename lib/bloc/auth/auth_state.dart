part of 'auth_bloc.dart';

/// Demo identities. Choosing one is the whole sign-in; no credentials exist.
class DemoProfile extends Equatable {
  const DemoProfile(this.id, this.name);
  final String id;
  final String name;

  @override
  List<Object?> get props => [id, name];
}

const List<DemoProfile> kDemoProfiles = [
  DemoProfile('alice', 'Alice'),
  DemoProfile('bob', 'Bob'),
];

DemoProfile? profileById(String? id) {
  for (final p in kDemoProfiles) {
    if (p.id == id) return p;
  }
  return null;
}

class AuthState extends Equatable {
  const AuthState({this.profile, this.session, this.signOutReason});

  final DemoProfile? profile;

  /// Live data and alert state for [profile]; null when signed out. A new
  /// instance per sign-in, compared by identity.
  final MonitorSession? session;
  final String? signOutReason;

  bool get isSignedIn => profile != null && session != null;

  @override
  List<Object?> get props => [profile, session, signOutReason];
}
