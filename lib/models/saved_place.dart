import 'package:flutter/material.dart';

enum PlaceIconType { home, work, airport, station, favorite }

extension PlaceIconTypeX on PlaceIconType {
  IconData get icon => switch (this) {
        PlaceIconType.home => Icons.home_rounded,
        PlaceIconType.work => Icons.work_rounded,
        PlaceIconType.airport => Icons.flight_takeoff_rounded,
        PlaceIconType.station => Icons.train_rounded,
        PlaceIconType.favorite => Icons.star_rounded,
      };

  static PlaceIconType fromName(String? value) {
    return PlaceIconType.values.firstWhere(
      (e) => e.name == value,
      orElse: () => PlaceIconType.favorite,
    );
  }
}

class SavedPlace {
  final String id;
  final String label;
  final String address;
  final PlaceIconType iconType;

  const SavedPlace({
    required this.id,
    required this.label,
    required this.address,
    required this.iconType,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'label': label,
        'address': address,
        'iconType': iconType.name,
      };

  factory SavedPlace.fromJson(Map<String, dynamic> json) => SavedPlace(
        id: json['id'] as String,
        label: json['label'] as String,
        address: json['address'] as String,
        iconType: PlaceIconTypeX.fromName(json['iconType'] as String?),
      );
}
