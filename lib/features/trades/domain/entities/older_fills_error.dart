import 'package:equatable/equatable.dart';

import 'package:wallet_monitor/core/hyperliquid/errors/api_exception.dart';

// Loading older fills failed. No cause means the range was too dense to page.
class OlderFillsError extends Equatable {
  const OlderFillsError([this.cause]);
  final ApiException? cause;

  @override
  List<Object?> get props => [cause];
}
