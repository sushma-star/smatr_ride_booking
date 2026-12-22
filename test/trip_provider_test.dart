import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_ridebooking/models/ride_type.dart';
import 'package:smart_ridebooking/models/trip_model.dart';
import 'package:smart_ridebooking/provider/budget_provider.dart';
import 'package:smart_ridebooking/provider/trip_provider.dart';
import 'package:smart_ridebooking/services/storage_service.dart';

import 'mock/fake_ride_simulator.dart';

void main() {
  late ProviderContainer container;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await StorageService.init();
    container = ProviderContainer(
      overrides: [
        rideSimulatorProvider.overrideWithValue(FakeRideSimulator()),
      ],
    );
  });

  tearDown(() => container.dispose());

  test('addTrip persists trip and restores on reload', () async {
    final notifier = container.read(tripProvider.notifier);
    final trip = Trip(
      id: 't1',
      pickup: 'Indiranagar',
      drop: 'MG Road',
      rideType: RideType.mini,
      fare: 155,
      distanceKm: 8.5,
      paymentMethod: PaymentMethod.upi,
      status: RideStatus.completed,
      dateTime: DateTime.now(),
    );

    await notifier.addTrip(trip, simulate: false);

    expect(container.read(tripProvider).length, 1);
    final reloaded = StorageService.loadTrips();
    expect(reloaded.single.id, 't1');
    expect(reloaded.single.rideType, RideType.mini);
    expect(reloaded.single.fare, 155);
  });

  test('updateStatus updates trip status and excludes cancelled from budget',
      () async {
    final notifier = container.read(tripProvider.notifier);
    final trip = Trip(
      id: 't2',
      pickup: 'A',
      drop: 'B',
      rideType: RideType.sedan,
      fare: 400,
      status: RideStatus.started,
      dateTime: DateTime.now(),
    );

    await notifier.addTrip(trip, simulate: false);
    expect(container.read(budgetProvider).spentFor(RideType.sedan), 400);

    await notifier.cancelTrip('t2');
    expect(container.read(tripProvider).single.status, RideStatus.cancelled);
    expect(container.read(budgetProvider).spentFor(RideType.sedan), 0);
  });

  test('rateTrip saves rating and review note', () async {
    final notifier = container.read(tripProvider.notifier);
    final trip = Trip(
      id: 't3',
      pickup: 'Home',
      drop: 'Airport',
      rideType: RideType.sedan,
      fare: 650,
      status: RideStatus.completed,
      dateTime: DateTime.now(),
    );

    await notifier.addTrip(trip, simulate: false);
    await notifier.rateTrip('t3', 5, reviewNote: 'Smooth driving');

    final updated = container.read(tripProvider).single;
    expect(updated.rating, 5);
    expect(updated.reviewNote, 'Smooth driving');
  });
}
