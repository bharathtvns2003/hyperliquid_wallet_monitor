import 'package:equatable/equatable.dart';

import 'package:wallet_monitor/core/hyperliquid/errors/api_exception.dart';
import 'package:wallet_monitor/features/trades/domain/entities/gap_reason.dart';

class SyncGap extends Equatable {
  const SyncGap(this.from, this.to, this.reason, {this.error});
  final int from;
  final int to;
  final GapReason reason;
  final ApiException? error; // set for couldNotRecover

  // The API has dropped these fills, so asking again cannot help.
  bool get canRetry => reason != GapReason.noLongerAvailable;

  @override
  List<Object?> get props => [from, to, reason, error];
}
