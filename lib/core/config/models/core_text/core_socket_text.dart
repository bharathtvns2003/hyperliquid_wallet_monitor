import 'package:wallet_monitor/core/config/json_config.dart';
import 'package:wallet_monitor/core/config/json_fields.dart';
import 'package:wallet_monitor/core/hyperliquid/entities/socket_error.dart';
import 'package:wallet_monitor/core/utils/format.dart';

class CoreSocketText {
  CoreSocketText.fromJson(Json json)
    : noNetwork = json.text('noNetwork'),
      couldNotOpen = json.text('couldNotOpen'),
      connectionFailed = json.text('connectionFailed'),
      connectionError = json.text('connectionError'),
      closedByServer = json.text('closedByServer'),
      serverError = json.text('serverError'),
      heartbeatTimedOut = json.text('heartbeatTimedOut');

  final String noNetwork;
  final String couldNotOpen;
  final String connectionFailed;
  final String connectionError;
  final String closedByServer;
  final String serverError;
  final String heartbeatTimedOut;

  String of(SocketError e, {String? serverMessage}) => switch (e) {
    SocketError.noNetwork => noNetwork,
    SocketError.couldNotOpen => couldNotOpen,
    SocketError.connectionFailed => connectionFailed,
    SocketError.connectionError => connectionError,
    SocketError.closedByServer => closedByServer,
    SocketError.serverError => visibleText(serverMessage) ?? serverError,
    SocketError.heartbeatTimedOut => heartbeatTimedOut,
  };
}
