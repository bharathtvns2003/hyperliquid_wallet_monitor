import 'dart:async';

import 'package:bloc/bloc.dart';

// One event at a time, in order. The next waits for the previous handler.
EventTransformer<E> sequential<E>() {
  return (events, mapper) => events.asyncExpand(mapper);
}

// Ignore new events while a handler is still running (e.g. refresh taps).
EventTransformer<E> droppable<E>() {
  return (events, mapper) => events.transform(_Droppable<E>(mapper));
}

// Last event in a burst, after duration. For the symbol field.
EventTransformer<E> debounce<E>(Duration duration) {
  return (events, mapper) =>
      events.transform(_Debounce<E>(duration)).asyncExpand(mapper);
}

class _Droppable<E> extends StreamTransformerBase<E, E> {
  const _Droppable(this.mapper);
  final EventMapper<E> mapper;

  @override
  Stream<E> bind(Stream<E> events) {
    late StreamController<E> controller;
    StreamSubscription<E>? outer;
    StreamSubscription<E>? inner;
    var closing = false;

    Future<void> maybeClose() async {
      if (!closing || inner != null) return;
      await controller.close();
    }

    controller = StreamController<E>(
      onListen: () {
        outer = events.listen(
          (event) {
            if (inner != null) return;
            inner = mapper(event).listen(
              controller.add,
              onError: controller.addError,
              onDone: () {
                inner = null;
                maybeClose();
              },
            );
          },
          onError: controller.addError,
          onDone: () {
            closing = true;
            maybeClose();
          },
        );
      },
      onCancel: () async {
        await inner?.cancel();
        await outer?.cancel();
      },
    );
    return controller.stream;
  }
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
