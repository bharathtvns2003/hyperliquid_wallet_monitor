import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/hyperliquid_socket.dart';

export '../../data/hyperliquid_socket.dart' show SocketState, SocketStatus;

part 'connection_event.dart';

/// Socket health, kept separate from fill data so "connected" and "last
/// trade" are never conflated. The state is the socket's own [SocketState].
class ConnectionBloc extends Bloc<ConnectionEvent, SocketState> {
  ConnectionBloc(HyperliquidSocket socket) : super(socket.state) {
    on<ConnectionStateChanged>((event, emit) => emit(event.socketState));
    _sub = socket.states.listen((s) => add(ConnectionStateChanged(s)));
  }

  late final StreamSubscription<SocketState> _sub;

  @override
  Future<void> close() async {
    await _sub.cancel();
    return super.close();
  }
}
