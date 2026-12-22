import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_ridebooking/core/constant.dart';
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

  test('initial budget uses default limits with zero spent', () {
    final state = container.read(budgetProvider);
    expect(state.limitFor(RideType.mini), 5000);
    expect(state.limitFor(RideType.sedan), 8000);
    expect(state.totalSpent, 0);
    expect(state.isLimitExceededFor(RideType.mini), false);
  });

  test('budget reactively sums only current month non-cancelled trips',
      () async {
    final notifier = container.read(tripProvider.notifier);
    final now = DateTime.now();

    await notifier.addTrip(
      Trip(
        id: '1',
        pickup: 'A',
        drop: 'B',
        rideType: RideType.mini,
        fare: 2000,
        status: RideStatus.completed,
        dateTime: now,
      ),
      simulate: false,
    );
    await notifier.addTrip(
      Trip(
        id: '2',
        pickup: 'C',
        drop: 'D',
        rideType: RideType.sedan,
        fare: 3000,
        status: RideStatus.completed,
        dateTime: now,
      ),
      simulate: false,
    );
    await notifier.addTrip(
      Trip(
        id: '3',
        pickup: 'E',
        drop: 'F',
        rideType: RideType.mini,
        fare: 900,
        status: RideStatus.cancelled,
        dateTime: now,
      ),
      simulate: false,
    );
    await notifier.addTrip(
      Trip(
        id: '4',
        pickup: 'G',
        drop: 'H',
        rideType: RideType.mini,
        fare: 500,
        status: RideStatus.completed,
        dateTime: DateTime(now.year, now.month - 1, 15),
      ),
      simulate: false,
    );

    final state = container.read(budgetProvider);
    expect(state.spentFor(RideType.mini), 2000);
    expect(state.spentFor(RideType.sedan), 3000);
    expect(state.spentFor(RideType.auto), 0);
    expect(state.totalSpent, 5000);
  });

  test('editing monthly budget limit persists and updates exceeded flag',
      () async {
    await container
        .read(budgetLimitsProvider.notifier)
        .setLimit(RideType.auto, 500);
    await container.read(tripProvider.notifier).addTrip(
          Trip(
            id: 'a1',
            pickup: 'X',
            drop: 'Y',
            rideType: RideType.auto,
            fare: 600,
            status: RideStatus.completed,
            dateTime: DateTime.now(),
          ),
          simulate: false,
        );

    final state = container.read(budgetProvider);
    expect(state.limitFor(RideType.auto), 500);
    expect(state.isLimitExceededFor(RideType.auto), true);
    expect(state.isLimitExceeded, true);
  });

  test('promo codes calculate eligibility and discounts accurately', () {
    final smart20 =
        AppConstants.promoCodes.firstWhere((p) => p.code == 'SMART20');
    final bike15 =
        AppConstants.promoCodes.firstWhere((p) => p.code == 'BIKE15');

    expect(smart20.calculateDiscount(500, RideType.sedan), 100);
    expect(smart20.calculateDiscount(2000, RideType.sedan), 150);
    expect(smart20.isEligible(50, RideType.mini), false);

    expect(bike15.isEligible(200, RideType.sedan), false);
    expect(bike15.calculateDiscount(200, RideType.bike), 30);
  });
}
