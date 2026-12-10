import 'dart:async';

import 'package:wallet_monitor/core/config/wallet_registry.dart';
import 'package:wallet_monitor/core/storage/app_storage.dart';
import 'package:wallet_monitor/features/alerts/data/models/alert_item_model.dart';
import 'package:wallet_monitor/features/alerts/data/models/alert_rule_model.dart';
import 'package:wallet_monitor/features/alerts/data/models/checkpoint_model.dart';
import 'package:wallet_monitor/features/alerts/domain/entities/alert_checkpoint.dart';
import 'package:wallet_monitor/features/alerts/domain/entities/alert_item.dart';
import 'package:wallet_monitor/features/alerts/domain/entities/alert_rule.dart';
import 'package:wallet_monitor/features/alerts/domain/rules/threshold_rules.dart';

const Duration _flushDelay = Duration(milliseconds: 500);

// One profile's rules, inbox and checkpoints. Rules are written straight
// away; the inbox and checkpoints change on every fill, so they're batched.
class AlertsRepository {
  AlertsRepository({
    required this.profileId,
    required this.registry,
    required this._storage,
    int Function()? nowMs,
  }) : _nowMs = nowMs ?? (() => DateTime.now().millisecondsSinceEpoch) {
    _load();
  }

  final String profileId;
  final WalletRegistry registry;
  final AppStorage _storage;
  final int Function() _nowMs;

  final Map<String, AlertRule> _rules = {};
  final Map<String, AlertCheckpoint> _checkpoints = {};
  List<AlertItem> _inbox = const [];

  final _ruleChanges = StreamController<Map<String, AlertRule>>.broadcast();
  final Set<String> _dirtyCheckpoints = {};
  bool _inboxDirty = false;
  Timer? _flushTimer;
  bool _active = true;

  // false after sign-out. Late fills and saves are ignored.
  bool get isActive => _active;
  int get now => _nowMs();

  Map<String, AlertRule> get rules => Map.unmodifiable(_rules);
  List<AlertItem> get inbox => _inbox;
  Stream<Map<String, AlertRule>> get ruleChanges => _ruleChanges.stream;

  AlertRule? ruleFor(String address) => _rules[address];
  AlertCheckpoint? checkpointFor(String address) => _checkpoints[address];

  AlertCheckpoint checkpoint(String address) =>
      _checkpoints.putIfAbsent(address, () => AlertCheckpoint(0, {}));

  void _load() {
    for (final w in registry.wallets) {
      final rule = AlertRuleModel.fromJson(
        _storage.readJson(AppStorage.ruleKey(profileId, w.address)),
      );
      if (rule != null) _rules[w.address] = rule;
      final ckpt = CheckpointModel.fromJson(
        _storage.readJson(AppStorage.checkpointKey(profileId, w.address)),
      );
      if (ckpt != null) _checkpoints[w.address] = ckpt;
    }
    final raw = _storage.readJson(AppStorage.inboxKey(profileId));
    if (raw is List) {
      _inbox = List.unmodifiable(
        raw.take(kInboxLimit).map(AlertItemModel.fromJson).nonNulls,
      );
    }
  }

  // Turning a rule on, or changing its threshold, starts the rule over: only
  // fills the app processes after that can alert. Activation is stamped on
  // the exchange's clock (the newest fill time this wallet has processed),
  // not the device's, so a phone clock running fast or slow cannot swallow
  // or admit fills. Returns false if rejected.
  Future<bool> saveRule({
    required String address,
    required double threshold,
    required bool enabled,
  }) async {
    if (!_active) return false;
    if (validateThreshold(threshold) != null) return false;
    if (registry.byAddress(address) == null) return false;
    final prev = _rules[address];
    final reactivated =
        enabled &&
        (prev == null || !prev.enabled || prev.threshold != threshold);
    final rule = AlertRule(
      threshold: threshold,
      enabled: enabled,
      activatedAt: reactivated || prev == null
          ? checkpoint(address).time
          : prev.activatedAt,
    );
    _rules[address] = rule;
    _ruleChanges.add(rules);
    await _storage.writeJson(
      AppStorage.ruleKey(profileId, address),
      AlertRuleModel.toJson(rule),
    );
    return true;
  }

  void checkpointMoved(String address) {
    _dirtyCheckpoints.add(address);
    _scheduleFlush();
  }

  void saveInbox(List<AlertItem> inbox) {
    _inbox = List.unmodifiable(inbox);
    _inboxDirty = true;
    _scheduleFlush();
  }

  void _scheduleFlush() {
    _flushTimer ??= Timer(_flushDelay, () {
      _flushTimer = null;
      flush();
    });
  }

  Future<void> flush() async {
    _flushTimer?.cancel();
    _flushTimer = null;
    final dirty = List.of(_dirtyCheckpoints);
    _dirtyCheckpoints.clear();
    for (final address in dirty) {
      final ckpt = _checkpoints[address];
      if (ckpt == null) continue;
      await _storage.writeJson(
        AppStorage.checkpointKey(profileId, address),
        CheckpointModel.toJson(ckpt),
      );
    }
    if (_inboxDirty) {
      _inboxDirty = false;
      await _storage.writeJson(
        AppStorage.inboxKey(profileId),
        _inbox.map(AlertItemModel.toJson).toList(),
      );
    }
  }

  // Sign-out: stop taking fills and write what's pending.
  Future<void> deactivate() async {
    _active = false;
    await flush();
  }

  Future<void> dispose() async {
    await deactivate();
    await _ruleChanges.close();
  }
}
