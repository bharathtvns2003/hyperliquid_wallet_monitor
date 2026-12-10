import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

part 'clock_event.dart';
part 'clock_state.dart';

/// Coarse wall clock for relative times ("12s ago") and retry countdowns.
/// One shared timer instead of one per row; stopped in the background.
class ClockBloc extends Bloc<ClockEvent, ClockState> {
  ClockBloc({this.interval = const Duration(seconds: 5)})
    : super(ClockState(DateTime.now())) {
    on<ClockStarted>(_onStarted);
    on<ClockStopped>((_, _) => _stop());
    on<_ClockTicked>((_, emit) => emit(ClockState(DateTime.now())));
  }

  final Duration interval;
  Timer? _timer;

  void _onStarted(ClockStarted event, Emitter<ClockState> emit) {
    emit(ClockState(DateTime.now()));
    _timer ??= Timer.periodic(interval, (_) {
      if (!isClosed) add(const _ClockTicked());
    });
  }

  void _stop() {
    _timer?.cancel();
    _timer = null;
  }

  @override
  Future<void> close() {
    _stop();
    return super.close();
  }
}
