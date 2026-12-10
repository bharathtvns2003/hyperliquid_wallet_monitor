part of 'alerts_bloc.dart';

sealed class AlertsEvent extends Equatable {
  const AlertsEvent();

  @override
  List<Object?> get props => [];
}

final class AlertsSnapshotReceived extends AlertsEvent {
  const AlertsSnapshotReceived(this.address, this.fills);
  final String address;
  final List<Fill> fills;

  @override
  List<Object?> get props => [address, fills];
}

final class AlertsLiveReceived extends AlertsEvent {
  const AlertsLiveReceived(this.address, this.fills);
  final String address;
  final List<Fill> fills;

  @override
  List<Object?> get props => [address, fills];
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

// A rule was saved through the repository (the settings form).
final class _AlertRulesChanged extends AlertsEvent {
  const _AlertRulesChanged(this.rules);
  final Map<String, AlertRule> rules;

  @override
  List<Object?> get props => [rules];
}
