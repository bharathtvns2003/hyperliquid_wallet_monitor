import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:wallet_monitor/core/hyperliquid/entities/socket_state.dart';
import 'package:wallet_monitor/core/hyperliquid/hyperliquid_socket.dart';

export 'package:wallet_monitor/core/hyperliquid/entities/socket_state.dart';
export 'package:wallet_monitor/core/hyperliquid/entities/socket_status.dart';

part 'connection_event.dart';
part 'connection_state.dart';

// Socket health only. A quiet wallet is still "live".
class ConnectionBloc extends Bloc<ConnectionEvent, SocketConnectionState> {
  ConnectionBloc(HyperliquidSocket socket)
    : super(SocketConnectionState(socket: socket.state)) {
    on<ConnectionStateChanged>(
      (event, emit) => emit(SocketConnectionState(socket: event.socketState)),
    );
    _sub = socket.states.listen((s) => add(ConnectionStateChanged(s)));
  }

  late final StreamSubscription<SocketState> _sub;

  @override
  Future<void> close() async {
    await _sub.cancel();
    return super.close();
  }
}
