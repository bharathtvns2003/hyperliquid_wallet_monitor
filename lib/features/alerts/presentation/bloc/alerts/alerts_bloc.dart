import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:wallet_monitor/core/hyperliquid/entities/fill.dart';
import 'package:wallet_monitor/core/utils/event_transformers.dart';
import 'package:wallet_monitor/features/alerts/data/repositories/alerts_repository.dart';
import 'package:wallet_monitor/features/alerts/domain/entities/alert_item.dart';
import 'package:wallet_monitor/features/alerts/domain/entities/alert_rule.dart';
import 'package:wallet_monitor/features/alerts/domain/rules/alert_matcher.dart';

export 'package:wallet_monitor/features/alerts/domain/entities/alert_item.dart';
export 'package:wallet_monitor/features/alerts/domain/entities/alert_rule.dart';

part 'alerts_event.dart';
part 'alerts_state.dart';

// Live/snapshot stay sequential so fills are evaluated in arrival order.
class AlertsBloc extends Bloc<AlertsEvent, AlertsState> {
  AlertsBloc(this._repo)
    : super(AlertsState(rules: _repo.rules, inbox: _repo.inbox)) {
    on<AlertsSnapshotReceived>(_onSnapshot, transformer: sequential());
    on<AlertsLiveReceived>(_onLive, transformer: sequential());
    on<AlertMarkedRead>(_onMarkedRead, transformer: droppable());
    on<AlertsAllMarkedRead>(_onAllMarkedRead, transformer: droppable());
    on<AlertsInboxCleared>(_onInboxCleared, transformer: droppable());
    on<_AlertRulesChanged>(
      (event, emit) => emit(state.copyWith(rules: event.rules)),
    );
    _rulesSub = _repo.ruleChanges.listen((r) => add(_AlertRulesChanged(r)));
  }

  final AlertsRepository _repo;
  late final StreamSubscription<Map<String, AlertRule>> _rulesSub;

  void _onSnapshot(AlertsSnapshotReceived event, Emitter<AlertsState> emit) {
    if (!_repo.isActive || event.fills.isEmpty) return;
    if (advancePastAll(_repo.checkpoint(event.address), event.fills)) {
      _repo.checkpointMoved(event.address);
    }
  }

  void _onLive(AlertsLiveReceived event, Emitter<AlertsState> emit) {
    if (!_repo.isActive || event.fills.isEmpty) return;
    final wallet = _repo.registry.byAddress(event.address);
    if (wallet == null) return;
    final match = matchFills(
      wallet: wallet,
      fills: event.fills,
      checkpoint: _repo.checkpoint(wallet.address),
      rule: _repo.ruleFor(wallet.address),
      existingIds: {for (final a in state.inbox) a.id},
      now: _repo.now,
    );
    if (match.checkpointMoved) _repo.checkpointMoved(wallet.address);
    if (match.created.isEmpty) return;
    final inbox = [...match.created, ...state.inbox].take(kInboxLimit).toList();
    _repo.saveInbox(inbox);
    emit(
      state.copyWith(
        inbox: List.unmodifiable(inbox),
        latestBatch: List.unmodifiable(match.created),
        batchSeq: state.batchSeq + 1,
      ),
    );
  }

  void _onMarkedRead(AlertMarkedRead event, Emitter<AlertsState> emit) {
    final idx = state.inbox.indexWhere((a) => a.id == event.id && !a.read);
    if (idx < 0) return;
    final inbox = List.of(state.inbox);
    inbox[idx] = inbox[idx].markedRead();
    _saveInbox(inbox, emit);
  }

  void _onAllMarkedRead(AlertsAllMarkedRead event, Emitter<AlertsState> emit) {
    if (state.unreadCount == 0) return;
    _saveInbox([
      for (final a in state.inbox) a.read ? a : a.markedRead(),
    ], emit);
  }

  void _onInboxCleared(AlertsInboxCleared event, Emitter<AlertsState> emit) {
    if (state.inbox.isEmpty) return;
    _saveInbox(const [], emit);
  }

  void _saveInbox(List<AlertItem> inbox, Emitter<AlertsState> emit) {
    _repo.saveInbox(inbox);
    emit(state.copyWith(inbox: List.unmodifiable(inbox)));
  }

  @override
  Future<void> close() async {
    await _rulesSub.cancel();
    return super.close();
  }
}
