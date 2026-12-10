part of 'clock_bloc.dart';

sealed class ClockEvent extends Equatable {
  const ClockEvent();

  @override
  List<Object?> get props => [];
}

final class ClockStarted extends ClockEvent {
  const ClockStarted();
}

final class ClockStopped extends ClockEvent {
  const ClockStopped();
}

final class _ClockTicked extends ClockEvent {
  const _ClockTicked();
}
