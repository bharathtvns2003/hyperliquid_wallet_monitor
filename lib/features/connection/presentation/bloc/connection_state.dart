part of 'connection_bloc.dart';

// Named to avoid Flutter's own ConnectionState (FutureBuilder).
class SocketConnectionState extends Equatable {
  const SocketConnectionState({required this.socket});

  final SocketState socket;

  @override
  List<Object?> get props => [socket];
}
