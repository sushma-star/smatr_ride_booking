import 'package:smart_ridebooking/models/trip_model.dart';
import 'package:smart_ridebooking/services/ride_simulator.dart';

class FakeRideSimulator extends RideSimulator {
  FakeRideSimulator() : super(stepDuration: Duration.zero);

  @override
  void simulate(Trip trip, void Function(Trip updated) onUpdate) {
    onUpdate(trip);
  }
}
