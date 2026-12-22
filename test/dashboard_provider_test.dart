import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_ridebooking/models/ride_type.dart';
import 'package:smart_ridebooking/models/trip_model.dart';
import 'package:smart_ridebooking/provider/dashboard_provider.dart';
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

  test('dashboardProvider computes completed totals, savings, and averages',
      () async {
    final tripNotifier = container.read(tripProvider.notifier);
    final now = DateTime.now();

    await tripNotifier.addTrip(
      Trip(
        id: '1',
        pickup: 'A',
        drop: 'B',
        rideType: RideType.mini,
        fare: 100,
        discount: 20,
        distanceKm: 5,
        rating: 4,
        status: RideStatus.completed,
        dateTime: now,
      ),
      simulate: false,
    );
    await tripNotifier.addTrip(
      Trip(
        id: '2',
        pickup: 'C',
        drop: 'D',
        rideType: RideType.sedan,
        fare: 200,
        discount: 30,
        distanceKm: 11,
        rating: 5,
        status: RideStatus.completed,
        dateTime: now,
      ),
      simulate: false,
    );
    await tripNotifier.addTrip(
      Trip(
        id: '3',
        pickup: 'E',
        drop: 'F',
        rideType: RideType.bike,
        fare: 80,
        status: RideStatus.started,
        dateTime: now,
      ),
      simulate: false,
    );

    final stats = container.read(dashboardProvider);
    expect(stats.totalTrips, 2);
    expect(stats.activeTripsCount, 1);
    expect(stats.totalAmount, 300);
    expect(stats.totalSavings, 50);
    expect(stats.totalDistanceKm, 16);
    expect(stats.averageFare, 150);
    expect(stats.averageRating, 4.5);
    expect(stats.weeklySpend.length, 7);
    expect(stats.weeklySpend.last.amount, 300);
  });
}
