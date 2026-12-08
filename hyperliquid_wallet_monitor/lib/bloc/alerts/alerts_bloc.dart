import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../config/wallets.dart';
import '../../data/fill.dart';
import '../../data/storage.dart';
import 'alert_models.dart';

export 'alert_models.dart';

part 'alerts_event.dart';
part 'alerts_state.dart';

/// Alert rules, checkpoints and inbox for one signed-in profile.
///
/// All handlers are synchronous, so fills are processed strictly in arrival
/// order and the checkpoint advances monotonically. Checkpoints are
/// processing bookkeeping rather than UI state, so they live in the bloc
/// (and storage) instead of [AlertsState].
class AlertsBloc extends Bloc<AlertsEvent, AlertsState> {
  AlertsBloc({
    required this.profileId,
    required AppStorage storage,
    required WalletRegistry registry,
    int Function()? nowMs,
  }) : _storage = storage,
       _registry = registry,
       _nowMs = nowMs ?? (() => DateTime.now().millisecondsSinceEpoch),
       super(_load(profileId, storage, registry)) {
    _checkpoints.addAll(_loadCheckpoints(profileId, storage, registry));
    on<AlertsSnapshotReceived>(_onSnapshot);
    on<AlertsLiveReceived>(_onLive);
    on<AlertRuleSaved>(_onRuleSaved);
    on<AlertMarkedRead>(_onMarkedRead);
    on<AlertsAllMarkedRead>(_onAllMarkedRead);
    on<AlertsInboxCleared>(_onInboxCleared);
    on<AlertsFlushRequested>((_, _) => _flush());
    on<AlertsDeactivated>(_onDeactivated);
  }

  final String profileId;
  final AppStorage _storage;
  final WalletRegistry _registry;
  final int Function() _nowMs;

  final Map<String, AlertCheckpoint> _checkpoints = {};
  final Set<String> _dirtyCheckpoints = {};
  bool _inboxDirty = false;
  Timer? _flushTimer;
  bool _active = true;

  AlertCheckpoint? checkpointFor(String address) => _checkpoints[address];

  static AlertsState _load(
    String profileId,
    AppStorage storage,
    WalletRegistry registry,
  ) {
    final rules = <String, AlertRule>{};
    for (final w in registry.wallets) {
      final rule = AlertRule.fromJson(
        storage.readJson(AppStorage.ruleKey(profileId, w.address)),
      );
      if (rule != null) rules[w.address] = rule;
    }
    final inbox = <AlertItem>[];
    final raw = storage.readJson(AppStorage.inboxKey(profileId));
    if (raw is List) {
      for (final r in raw.take(kInboxLimit)) {
        final item = AlertItem.fromJson(r);
        if (item != null) inbox.add(item);
      }
    }
    return AlertsState(
      rules: Map.unmodifiable(rules),
      inbox: List.unmodifiable(inbox),
    );
  }

  static Map<String, AlertCheckpoint> _loadCheckpoints(
    String profileId,
    AppStorage storage,
    WalletRegistry registry,
  ) {
    final result = <String, AlertCheckpoint>{};
    for (final w in registry.wallets) {
      final ckpt = AlertCheckpoint.fromJson(
        storage.readJson(AppStorage.checkpointKey(profileId, w.address)),
      );
      if (ckpt != null) result[w.address] = ckpt;
    }
    return result;
  }

  /// Enabling a rule (or changing the threshold of an enabled rule) resets
  /// [AlertRule.activatedAt], so only fills executed afterwards can alert.
  Future<void> _onRuleSaved(
    AlertRuleSaved event,
    Emitter<AlertsState> emit,
  ) async {
    if (!_active) return;
    if (validateThreshold(event.threshold) != null) return;
    if (_registry.byAddress(event.address) == null) return;
    final prev = state.rules[event.address];
    final reactivated =
        event.enabled &&
        (prev == null || !prev.enabled || prev.threshold != event.threshold);
    final rule = AlertRule(
      threshold: event.threshold,
      enabled: event.enabled,
      activatedAt: reactivated ? _nowMs() : (prev?.activatedAt ?? _nowMs()),
    );
    emit(
      state.copyWith(
        rules: Map.unmodifiable({...state.rules, event.address: rule}),
      ),
    );
    await _storage.writeJson(
      AppStorage.ruleKey(profileId, event.address),
      rule.toJson(),
    );
  }

  /// Advances the checkpoint without alerting.
  void _onSnapshot(AlertsSnapshotReceived event, Emitter<AlertsState> emit) {
    if (!_active || event.fills.isEmpty) return;
    final ckpt = _checkpoints.putIfAbsent(
      event.address,
      () => AlertCheckpoint(0, {}),
    );
    var changed = false;
    for (final f in event.fills) {
      changed = ckpt.advance(f) || changed;
    }
    if (changed) _markCheckpointDirty(event.address);
  }

  void _onLive(AlertsLiveReceived event, Emitter<AlertsState> emit) {
    if (!_active || event.fills.isEmpty) return;
    final address = event.address;
    final wallet = _registry.byAddress(address);
    if (wallet == null) return;
    final ckpt = _checkpoints.putIfAbsent(
      address,
      () => AlertCheckpoint(0, {}),
    );
    final rule = state.rules[address];
    // Oldest first so the checkpoint advances monotonically.
    final sorted = List.of(event.fills)..sort((a, b) => b.compareTo(a));
    final existingIds = {for (final a in state.inbox) a.id};
    final created = <AlertItem>[];
    var changed = false;
    for (final f in sorted) {
      if (ckpt.isProcessed(f)) continue;
      changed = ckpt.advance(f) || changed;
      if (rule == null || !rule.enabled) continue;
      if (f.time < rule.activatedAt) continue;
      if (f.notional < rule.threshold) continue;
      final id = '$address|${f.key}';
      if (!existingIds.add(id)) continue;
      created.add(
        AlertItem(
          id: id,
          address: address,
          label: wallet.label,
          coin: f.coin,
          side: f.side,
          px: f.px,
          sz: f.sz,
          notional: f.notional,
          threshold: rule.threshold,
          fillTime: f.time,
          createdAt: _nowMs(),
        ),
      );
    }
    if (changed) _markCheckpointDirty(address);
    if (created.isEmpty) return;
    final newest = created.reversed.toList();
    _inboxDirty = true;
    _scheduleFlush();
    emit(
      state.copyWith(
        inbox: List.unmodifiable([...newest, ...state.inbox].take(kInboxLimit)),
        latestBatch: List.unmodifiable(newest),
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

  Future<void> _onDeactivated(
    AlertsDeactivated event,
    Emitter<AlertsState> emit,
  ) async {
    _active = false;
    await _flush();
  }

  void _saveInbox(List<AlertItem> inbox, Emitter<AlertsState> emit) {
    _inboxDirty = true;
    _scheduleFlush();
    emit(state.copyWith(inbox: List.unmodifiable(inbox)));
  }

  void _markCheckpointDirty(String address) {
    _dirtyCheckpoints.add(address);
    _scheduleFlush();
  }

  void _scheduleFlush() {
    if (isClosed) return;
    _flushTimer ??= Timer(const Duration(milliseconds: 500), () {
      _flushTimer = null;
      if (!isClosed) add(const AlertsFlushRequested());
    });
  }

  /// Writes pending checkpoint/inbox changes.
  Future<void> _flush() async {
    _flushTimer?.cancel();
    _flushTimer = null;
    final dirty = List.of(_dirtyCheckpoints);
    _dirtyCheckpoints.clear();
    for (final address in dirty) {
      final ckpt = _checkpoints[address];
      if (ckpt == null) continue;
      await _storage.writeJson(
        AppStorage.checkpointKey(profileId, address),
        ckpt.toJson(),
      );
    }
    if (_inboxDirty) {
      _inboxDirty = false;
      await _storage.writeJson(
        AppStorage.inboxKey(profileId),
        state.inbox.map((a) => a.toJson()).toList(),
      );
    }
  }

  @override
  Future<void> close() async {
    _active = false;
    await _flush();
    return super.close();
  }
}
