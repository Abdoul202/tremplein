import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

EventTransformer<Event> droppable<Event>() {
  return (events, mapper) => _dropWhileBusy<Event>(events, mapper);
}

Stream<Event> _dropWhileBusy<Event>(
  Stream<Event> events,
  Stream<Event> Function(Event event) mapper,
) {
  late StreamController<Event> controller;
  StreamSubscription<Event>? sourceSubscription;
  StreamSubscription<Event>? activeSubscription;
  var busy = false;

  void cancelActive() {
    activeSubscription?.cancel();
    activeSubscription = null;
    busy = false;
  }

  controller = StreamController<Event>(
    onListen: () {
      sourceSubscription = events.listen(
        (event) {
          if (busy) {
            return;
          }
          busy = true;
          activeSubscription = mapper(event).listen(
            controller.add,
            onError: controller.addError,
            onDone: () {
              activeSubscription = null;
              busy = false;
            },
          );
        },
        onError: controller.addError,
        onDone: () {
          cancelActive();
          controller.close();
        },
      );
    },
    onPause: () {
      sourceSubscription?.pause();
      activeSubscription?.pause();
    },
    onResume: () {
      sourceSubscription?.resume();
      activeSubscription?.resume();
    },
    onCancel: () {
      sourceSubscription?.cancel();
      cancelActive();
    },
  );
  return controller.stream;
}
