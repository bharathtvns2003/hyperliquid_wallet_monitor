import 'package:equatable/equatable.dart';

import 'package:wallet_monitor/core/hyperliquid/entities/socket_error.dart';
import 'package:wallet_monitor/core/hyperliquid/entities/socket_status.dart';

class SocketState extends Equatable {
  const SocketState({
    required this.status,
    this.lastMessageAt,
    this.nextRetryAt,
    this.lastError,
    this.serverMessage,
    this.connectedSince,
  });

  final SocketStatus status;

  final DateTime? lastMessageAt; // any frame, including pong. not "last trade"
  final DateTime? nextRetryAt;
  final SocketError? lastError;
  final String? serverMessage;
  final DateTime? connectedSince;

  @override
  List<Object?> get props => [
    status,
    lastMessageAt,
    nextRetryAt,
    lastError,
    serverMessage,
    connectedSince,
  ];
}
