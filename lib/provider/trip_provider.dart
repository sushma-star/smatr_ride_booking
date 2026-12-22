import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constant.dart';
import '../models/trip_model.dart';
import '../services/ride_simulator.dart';
import '../services/storage_service.dart';

class RideEvent {
  final int sequence;
  final String tripId;
  final String message;
  final RideStatus status;

  const RideEvent({
    required this.sequence,
    required this.tripId,
    required this.message,
    required this.status,
  });
}

final rideEventProvider = NotifierProvider<RideEventNotifier, RideEvent?>(
  RideEventNotifier.new,
);

class RideEventNotifier extends Notifier<RideEvent?> {
  int _seq = 0;

  @override
  RideEvent? build() => null;

  void emit(String tripId, RideStatus status, String message) {
    _seq++;
    state = RideEvent(
      sequence: _seq,
      tripId: tripId,
      message: message,
      status: status,
    );
  }

  void clear() => state = null;
}

final rideSimulatorProvider = Provider<RideSimulator>((ref) {
  final simulator = RideSimulator();
  ref.onDispose(simulator.dispose);
  return simulator;
});

final tripProvider = NotifierProvider<TripNotifier, List<Trip>>(
  TripNotifier.new,
);

class TripNotifier extends Notifier<List<Trip>> {
  @override
  List<Trip> build() {
    return StorageService.loadTrips();
  }

  RideSimulator get _simulator => ref.read(rideSimulatorProvider);

  void _emitStatus(Trip trip) {
    final message = switch (trip.status) {
      RideStatus.requested => 'Ride requested • Finding a nearby driver...',
      RideStatus.driverAssigned =>
        '${trip.driver?.name ?? "Driver"} assigned • Arriving soon',
      RideStatus.started => 'Ride started • Enjoy your trip!',
      RideStatus.completed => 'Ride completed • ₹${trip.fare.toInt()} paid',
      RideStatus.cancelled => 'Ride cancelled',
    };
    ref.read(rideEventProvider.notifier).emit(trip.id, trip.status, message);
  }

  Future<void> _persist(List<Trip> next) async {
    state = next;
    await StorageService.saveTrips(next);
  }

  Future<void> addTrip(Trip trip, {bool simulate = true}) async {
    final next = [trip, ...state.where((t) => t.id != trip.id)];
    await _persist(next);

    if (simulate && !trip.isScheduled && trip.status != RideStatus.completed && trip.status != RideStatus.cancelled) {
      _simulator.simulate(trip, (updatedTrip) async {
        if (!ref.mounted) return;
        final current = state.where((t) => t.id == updatedTrip.id).firstOrNull;
        if (current == null || current.status == RideStatus.cancelled) {
          _simulator.cancel(updatedTrip.id);
          return;
        }
        final updatedList = [
          for (final t in state)
            if (t.id == updatedTrip.id) updatedTrip else t,
        ];
        await _persist(updatedList);
        _emitStatus(updatedTrip);
      });
    } else if (trip.status == RideStatus.completed || trip.isScheduled) {
      ref.read(rideEventProvider.notifier).emit(
            trip.id,
            trip.status,
            trip.isScheduled
                ? 'Ride scheduled for later!'
                : 'Trip saved • ₹${trip.fare.toInt()}',
          );
    }
  }

  Future<void> restoreTrip(Trip trip) async {
    final next = [trip, ...state.where((t) => t.id != trip.id)];
    await _persist(next);
  }

  Future<void> updateTrip(Trip updatedTrip) async {
    _simulator.cancel(updatedTrip.id);
    final exists = state.any((t) => t.id == updatedTrip.id);
    final next = exists
        ? [
            for (final t in state)
              if (t.id == updatedTrip.id) updatedTrip else t,
          ]
        : [updatedTrip, ...state];
    await _persist(next);
  }

  Future<void> updateStatus(String id, RideStatus status) async {
    final existing = state.where((t) => t.id == id).firstOrNull;
    if (existing == null) return;
    if (status == RideStatus.completed || status == RideStatus.cancelled) {
      _simulator.cancel(id);
    }
    final updated = existing.copyWith(
      status: status,
      driver: existing.driver ??
          (status != RideStatus.requested && status != RideStatus.cancelled
              ? AppConstants.pickDriver(existing.rideType, existing.id)
              : null),
    );
    await _persist([
      for (final t in state)
        if (t.id == id) updated else t,
    ]);
    _emitStatus(updated);
  }

  Future<void> cancelTrip(String id) => updateStatus(id, RideStatus.cancelled);

  Future<void> rateTrip(String id, int rating, {String? reviewNote}) async {
    final existing = state.where((t) => t.id == id).firstOrNull;
    if (existing == null) return;
    final updated = existing.copyWith(
      rating: rating.clamp(1, 5),
      reviewNote: reviewNote?.trim().isEmpty ?? true ? null : reviewNote!.trim(),
    );
    await _persist([
      for (final t in state)
        if (t.id == id) updated else t,
    ]);
  }

  Future<void> deleteTrip(String id) async {
    _simulator.cancel(id);
    await _persist(state.where((t) => t.id != id).toList());
  }

  Future<void> loadDemoTrips() async {
    final demo = AppConstants.buildDemoTrips();
    final existingIds = state.map((t) => t.id).toSet();
    final toAdd = demo.where((d) => !existingIds.contains(d.id)).toList();
    if (toAdd.isEmpty) return;
    await _persist([...toAdd, ...state]);
  }

  Future<void> clearAllTrips() async {
    _simulator.dispose();
    await _persist([]);
  }
}
