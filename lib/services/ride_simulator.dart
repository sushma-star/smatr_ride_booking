import 'dart:async';
import '../core/constant.dart';
import '../models/trip_model.dart';

class RideSimulator {
  final Duration stepDuration;
  final Map<String, List<Timer>> _activeTimers = {};

  RideSimulator({this.stepDuration = const Duration(seconds: 4)});

  void simulate(Trip trip, void Function(Trip updated) onUpdate) {
    cancel(trip.id);

    final driver = trip.driver ?? AppConstants.pickDriver(trip.rideType, trip.id);
    final timers = <Timer>[];
    _activeTimers[trip.id] = timers;

    final requested = trip.copyWith(status: RideStatus.requested);
    onUpdate(requested);

    timers.add(Timer(stepDuration, () {
      onUpdate(requested.copyWith(
        status: RideStatus.driverAssigned,
        driver: driver,
      ));
    }));

    timers.add(Timer(stepDuration * 2, () {
      onUpdate(requested.copyWith(
        status: RideStatus.started,
        driver: driver,
      ));
    }));

    timers.add(Timer(stepDuration * 3, () {
      onUpdate(requested.copyWith(
        status: RideStatus.completed,
        driver: driver,
      ));
      _activeTimers.remove(trip.id);
    }));
  }

  void cancel(String tripId) {
    final timers = _activeTimers.remove(tripId);
    if (timers != null) {
      for (final t in timers) {
        t.cancel();
      }
    }
  }

  void dispose() {
    for (final timers in _activeTimers.values) {
      for (final t in timers) {
        t.cancel();
      }
    }
    _activeTimers.clear();
  }
}
