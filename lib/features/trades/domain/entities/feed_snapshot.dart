import 'package:equatable/equatable.dart';

import 'package:wallet_monitor/core/hyperliquid/entities/fill.dart';
import 'package:wallet_monitor/core/hyperliquid/errors/api_exception.dart';
import 'package:wallet_monitor/features/trades/domain/entities/history_status.dart';
import 'package:wallet_monitor/features/trades/domain/entities/older_fills_error.dart';
import 'package:wallet_monitor/features/trades/domain/entities/sync_gap.dart';
import 'package:wallet_monitor/features/trades/domain/entities/sync_status.dart';

class FeedSnapshot extends Equatable {
  const FeedSnapshot({
    this.fills = const [],
    this.version = 0,
    this.historyStatus = HistoryStatus.notLoaded,
    this.historyError,
    this.reachedStart = false,
    this.atCapacity = false,
    this.loadingOlder = false,
    this.olderError,
    this.syncStatus = SyncStatus.waiting,
    this.gaps = const [],
    this.snapshotSeen = false,
    this.malformedCount = 0,
    this.refreshing = false,
    this.refreshError,
  });

  final List<Fill> fills; // newest first

  // Equality uses this, not the fill list (up to 10k rows).
  final int version;
  final HistoryStatus historyStatus;
  final ApiException? historyError;
  final bool reachedStart;

  // The list is full, so older fills would be dropped as soon as they load.
  final bool atCapacity;
  final bool loadingOlder;
  final OlderFillsError? olderError;
  final SyncStatus syncStatus;
  final List<SyncGap> gaps;
  final bool snapshotSeen;
  final int malformedCount;

  // Manual refresh while history is already loaded. Failure keeps fills.
  final bool refreshing;
  final ApiException? refreshError;

  Fill? get latest => fills.isEmpty ? null : fills.first;

  bool get hasLoadedSomething =>
      snapshotSeen || historyStatus == HistoryStatus.loaded;

  @override
  List<Object?> get props => [
    version,
    historyStatus,
    historyError,
    reachedStart,
    atCapacity,
    loadingOlder,
    olderError,
    syncStatus,
    gaps,
    snapshotSeen,
    malformedCount,
    refreshing,
    refreshError,
  ];
}
