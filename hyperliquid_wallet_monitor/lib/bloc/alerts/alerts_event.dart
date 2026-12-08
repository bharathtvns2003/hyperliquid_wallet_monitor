part of 'alerts_bloc.dart';

sealed class AlertsEvent extends Equatable {
  const AlertsEvent();

  @override
  List<Object?> get props => [];
}

/// Snapshot fills (initial and after each reconnect): history only.
final class AlertsSnapshotReceived extends AlertsEvent {
  const AlertsSnapshotReceived(this.address, this.fills);
  final String address;
  final List<Fill> fills;

  @override
  List<Object?> get props => [address, fills];
}

/// Streaming fills received while the app is in the foreground.
final class AlertsLiveReceived extends AlertsEvent {
  const AlertsLiveReceived(this.address, this.fills);
  final String address;
  final List<Fill> fills;

  @override
  List<Object?> get props => [address, fills];
}

/// Save a (pre-validated) rule for a configured wallet.
final class AlertRuleSaved extends AlertsEvent {
  const AlertRuleSaved({
    required this.address,
    required this.threshold,
    required this.enabled,
  });
  final String address;
  final double threshold;
  final bool enabled;

  @override
  List<Object?> get props => [address, threshold, enabled];
}

final class AlertMarkedRead extends AlertsEvent {
  const AlertMarkedRead(this.id);
  final String id;

  @override
  List<Object?> get props => [id];
}

final class AlertsAllMarkedRead extends AlertsEvent {
  const AlertsAllMarkedRead();
}

final class AlertsInboxCleared extends AlertsEvent {
  const AlertsInboxCleared();
}

/// Persist pending checkpoint/inbox changes now (e.g. app backgrounded).
final class AlertsFlushRequested extends AlertsEvent {
  const AlertsFlushRequested();
}

/// Profile signed out: ignore every later fill and edit.
final class AlertsDeactivated extends AlertsEvent {
  const AlertsDeactivated();
}
