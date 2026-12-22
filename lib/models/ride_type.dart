import 'package:flutter/material.dart';
import '../core/colors.dart';

enum RideType { mini, sedan, auto, bike }

extension RideTypeX on RideType {
  String get label => switch (this) {
        RideType.mini => 'MINI',
        RideType.sedan => 'SEDAN',
        RideType.auto => 'AUTO',
        RideType.bike => 'BIKE',
      };

  String get title => switch (this) {
        RideType.mini => 'Mini Hatchback',
        RideType.sedan => 'Prime Sedan',
        RideType.auto => 'Auto Rickshaw',
        RideType.bike => 'Quick Bike',
      };

  String get subtitle => switch (this) {
        RideType.mini => 'AC • Comfy everyday',
        RideType.sedan => 'Spacious • Top rated',
        RideType.auto => 'Zero surge • Local',
        RideType.bike => 'Fastest in traffic',
      };

  int get seats => switch (this) {
        RideType.mini => 4,
        RideType.sedan => 4,
        RideType.auto => 3,
        RideType.bike => 1,
      };

  double get baseFare => switch (this) {
        RideType.mini => 45,
        RideType.sedan => 75,
        RideType.auto => 30,
        RideType.bike => 20,
      };

  double get perKmRate => switch (this) {
        RideType.mini => 13,
        RideType.sedan => 18,
        RideType.auto => 11,
        RideType.bike => 7,
      };

  int get etaMinutes => switch (this) {
        RideType.mini => 4,
        RideType.sedan => 6,
        RideType.auto => 3,
        RideType.bike => 2,
      };

  IconData get icon => switch (this) {
        RideType.mini => Icons.directions_car_rounded,
        RideType.sedan => Icons.local_taxi_rounded,
        RideType.auto => Icons.electric_rickshaw_rounded,
        RideType.bike => Icons.two_wheeler_rounded,
      };

  Color get color => switch (this) {
        RideType.mini => AppColors.miniColor,
        RideType.sedan => AppColors.sedanColor,
        RideType.auto => AppColors.autoColor,
        RideType.bike => AppColors.bikeColor,
      };

  double estimateFare(double distanceKm) {
    final km = distanceKm.clamp(0.5, 500.0);
    return (baseFare + km * perKmRate).roundToDouble();
  }

  static RideType fromName(String? value) {
    return RideType.values.firstWhere(
      (e) => e.name == value,
      orElse: () => RideType.mini,
    );
  }
}
