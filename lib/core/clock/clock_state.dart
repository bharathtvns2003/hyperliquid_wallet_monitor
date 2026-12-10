part of 'clock_bloc.dart';

class ClockState extends Equatable {
  const ClockState(this.now);
  final DateTime now;

  @override
  List<Object?> get props => [now];
}
