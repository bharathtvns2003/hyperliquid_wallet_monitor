part of 'clock_bloc.dart';

sealed class ClockEvent extends Equatable {
  const ClockEvent();

  @override
  List<Object?> get props => [];
}

/// App foregrounded: tick (and emit the current time immediately).
final class ClockStarted extends ClockEvent {
  const ClockStarted();
}

/// App backgrounded: stop ticking.
final class ClockStopped extends ClockEvent {
  const ClockStopped();
}

final class _ClockTicked extends ClockEvent {
  const _ClockTicked();
}
