import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:wallet_monitor/core/config/entities/wallet_info.dart';
import 'package:wallet_monitor/core/utils/event_transformers.dart';
import 'package:wallet_monitor/features/trades/data/repositories/wallet_feed_repository.dart';
import 'package:wallet_monitor/features/trades/domain/entities/feed_snapshot.dart';

export 'package:wallet_monitor/features/trades/domain/entities/feed_snapshot.dart';
export 'package:wallet_monitor/features/trades/domain/entities/older_fills_error.dart';
export 'package:wallet_monitor/features/trades/domain/entities/sync_status.dart';
export 'package:wallet_monitor/features/trades/domain/entities/history_status.dart';
export 'package:wallet_monitor/features/trades/domain/entities/sync_gap.dart';
export 'package:wallet_monitor/features/trades/domain/entities/gap_reason.dart';

part 'wallet_feed_event.dart';
part 'wallet_feed_state.dart';

// Mirrors one wallet's repository for the watchlist and the badges.
// Closing this does not stop the repository; the session owns it.
class WalletFeedBloc extends Bloc<WalletFeedEvent, WalletFeedState> {
  WalletFeedBloc(this.repository)
    : super(WalletFeedState(feed: repository.current)) {
    on<_WalletFeedChanged>(
      (event, emit) => emit(WalletFeedState(feed: event.feed)),
    );
    // droppable: ignore taps while an API call for that action is in flight.
    on<WalletFeedHistoryRetried>(
      (_, _) => repository.loadHistory(),
      transformer: droppable(),
    );
    on<WalletFeedRefreshRequested>(
      (_, _) => repository.refreshHistory(),
      transformer: droppable(),
    );
    on<WalletFeedRefreshErrorCleared>(
      (_, _) => repository.clearRefreshError(),
    );
    on<WalletFeedOlderRequested>(
      (_, _) => repository.loadOlder(),
      transformer: droppable(),
    );
    on<WalletFeedGapRetryRequested>(
      (_, _) => repository.retryGaps(),
      transformer: droppable(),
    );
    _sub = repository.snapshots.listen((s) => add(_WalletFeedChanged(s)));
  }

  final WalletFeedRepository repository;
  late final StreamSubscription<FeedSnapshot> _sub;

  WalletInfo get wallet => repository.wallet;

  @override
  Future<void> close() async {
    await _sub.cancel();
    return super.close();
  }
}
