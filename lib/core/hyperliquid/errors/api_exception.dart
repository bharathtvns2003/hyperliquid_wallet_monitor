import 'package:equatable/equatable.dart';

import 'package:wallet_monitor/core/hyperliquid/errors/api_error.dart';

class ApiException extends Equatable implements Exception {
  const ApiException(this.error, {this.statusCode});
  final ApiError error;
  final int? statusCode; // set for httpError

  @override
  List<Object?> get props => [error, statusCode];
}
