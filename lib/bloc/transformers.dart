import 'dart:async';

import 'package:bloc/bloc.dart';

/// Processes only the last event of a burst, [duration] after it arrived.
/// Used for typing so a 10k-row filter does not run on every keystroke.
EventTransformer<E> debounce<E>(Duration duration) {
  return (events, mapper) =>
      events.transform(_Debounce<E>(duration)).asyncExpand(mapper);
}

class _Debounce<E> extends StreamTransformerBase<E, E> {
  const _Debounce(this.duration);
  final Duration duration;

  @override
  Stream<E> bind(Stream<E> stream) {
    late StreamController<E> controller;
    StreamSubscription<E>? sub;
    Timer? timer;
    controller = StreamController<E>(
      onListen: () {
        sub = stream.listen(
          (e) {
            timer?.cancel();
            timer = Timer(duration, () => controller.add(e));
          },
          onError: controller.addError,
          onDone: () {
            timer?.cancel();
            controller.close();
          },
        );
      },
      onPause: () => sub?.pause(),
      onResume: () => sub?.resume(),
      onCancel: () {
        timer?.cancel();
        return sub?.cancel();
      },
    );
    return controller.stream;
  }
}
