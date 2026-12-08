part of 'connection_bloc.dart';

sealed class ConnectionEvent extends Equatable {
  const ConnectionEvent();

  @override
  List<Object?> get props => [];
}

/// The socket reported a new connection state.
final class ConnectionStateChanged extends ConnectionEvent {
  const ConnectionStateChanged(this.socketState);
  final SocketState socketState;

  @override
  List<Object?> get props => [socketState];
}
