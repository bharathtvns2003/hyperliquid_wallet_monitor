part of 'session_bloc.dart';

class SessionState extends Equatable {
  const SessionState({this.session});

  final MonitorSession? session; // new object per sign-in. null when signed out

  @override
  List<Object?> get props => [session];
}
