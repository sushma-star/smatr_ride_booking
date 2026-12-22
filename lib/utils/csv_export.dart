import 'dart:io';
import 'package:csv/csv.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../models/ride_type.dart';
import '../models/trip_model.dart';

Future<void> exportTrips(BuildContext context, List<Trip> trips) async {
  if (trips.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('No trips available to export')),
    );
    return;
  }

  try {
    final rows = <List<Object?>>[
      [
        'ID',
        'Pickup',
        'Drop',
        'Ride Type',
        'Distance (km)',
        'Original Fare',
        'Discount',
        'Final Fare',
        'Promo Code',
        'Payment',
        'Status',
        'Driver',
        'Rating',
        'DateTime',
      ],
      ...trips.map(
        (t) => [
          t.id,
          t.pickup,
          t.drop,
          t.rideType.label,
          t.distanceKm.toStringAsFixed(1),
          (t.originalFare ?? t.fare).toStringAsFixed(0),
          t.discount.toStringAsFixed(0),
          t.fare.toStringAsFixed(0),
          t.promoCode ?? '',
          t.paymentMethod.label,
          t.status.label,
          t.driver?.name ?? '',
          t.rating ?? '',
          DateFormat('yyyy-MM-dd HH:mm').format(t.dateTime),
        ],
      ),
    ];

    final csvData = csv.encode(rows);
    final tempDir = await getTemporaryDirectory();
    final file = File(
      '${tempDir.path}/smart_ride_trips_${DateTime.now().millisecondsSinceEpoch}.csv',
    );
    await file.writeAsString(csvData);

    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path)],
        text: 'Smart Ride Booking — Trip History Export (${trips.length} trips)',
      ),
    );
  } catch (e) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Failed to export trips: $e')),
    );
  }
}

Future<void> shareTripReceipt(BuildContext context, Trip trip) async {
  final dateStr = DateFormat('dd MMM yyyy, hh:mm a').format(trip.dateTime);
  final buffer = StringBuffer()
    ..writeln('Smart Ride Receipt')
    ..writeln('--------------------------')
    ..writeln('From: ${trip.pickup}')
    ..writeln('To: ${trip.drop}')
    ..writeln('Ride: ${trip.rideType.title} (${trip.distanceKm.toStringAsFixed(1)} km)')
    ..writeln('Status: ${trip.status.label}')
    ..writeln('Date: $dateStr')
    ..writeln('Payment: ${trip.paymentMethod.label}');
  if (trip.driver != null) {
    buffer.writeln('Driver: ${trip.driver!.name} (${trip.driver!.vehicleNumber})');
  }
  if (trip.promoCode != null && trip.discount > 0) {
    buffer.writeln('Original Fare: ₹${(trip.originalFare ?? trip.fare).toInt()}');
    buffer.writeln('Promo (${trip.promoCode}): -₹${trip.discount.toInt()}');
  }
  buffer
    ..writeln('Total Paid: ₹${trip.fare.toInt()}')
    ..writeln(trip.rating != null ? 'Rating: ${'★' * trip.rating!}' : '');

  try {
    await SharePlus.instance.share(
      ShareParams(text: buffer.toString().trim()),
    );
  } catch (e) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Could not share receipt: $e')),
    );
  }
}
