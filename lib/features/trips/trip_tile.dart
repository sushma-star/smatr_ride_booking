import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/colors.dart';
import '../../models/ride_type.dart';
import '../../models/trip_model.dart';
import '../../provider/trip_provider.dart';
import '../../widgets/animated_fare.dart';
import '../../widgets/driver_tracker.dart';
import '../../widgets/ride_status_chip.dart';
import '../booking/live_booking_screen.dart';
import 'add_trip_screen.dart';

class TripTile extends ConsumerWidget {
  final Trip trip;
  final int index;
  final ValueChanged<Trip>? onRebook;

  const TripTile({
    super.key,
    required this.trip,
    required this.index,
    this.onRebook,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isActive = trip.status.isActive;

    return Dismissible(
      key: ValueKey(trip.id),
      direction: DismissDirection.endToStart,
      background: Container(
        margin: const EdgeInsets.only(bottom: 12),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 22),
        decoration: BoxDecoration(
          color: AppColors.danger,
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Icon(Icons.delete_outline_rounded, color: Colors.white),
            SizedBox(width: 6),
            Text(
              'Delete',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
      onDismissed: (_) {
        final deleted = trip;
        ref.read(tripProvider.notifier).deleteTrip(deleted.id);
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text('Deleted "${deleted.drop}" ride'),
              action: SnackBarAction(
                label: 'UNDO',
                textColor: AppColors.primaryLight,
                onPressed: () {
                  ref.read(tripProvider.notifier).restoreTrip(deleted);
                },
              ),
            ),
          );
      },
      child: Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Material(
          color: isDark ? AppColors.cardDark : Colors.white,
          borderRadius: BorderRadius.circular(20),
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => LiveBookingScreen(tripId: trip.id),
                ),
              );
            },
            child: Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isActive
                      ? trip.status.color.withValues(alpha: 0.5)
                      : (isDark
                          ? AppColors.borderDark
                          : AppColors.borderLight),
                  width: isActive ? 1.4 : 1,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(9),
                        decoration: BoxDecoration(
                          color: trip.rideType.color
                              .withValues(alpha: isDark ? 0.22 : 0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          trip.rideType.icon,
                          size: 20,
                          color: trip.rideType.color,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              trip.rideType.title,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 13.5,
                              ),
                            ),
                            Text(
                              DateFormat('dd MMM • hh:mm a')
                                  .format(trip.dateTime),
                              style: theme.textTheme.bodySmall
                                  ?.copyWith(fontSize: 11.5),
                            ),
                          ],
                        ),
                      ),
                      RideStatusChip(status: trip.status, compact: true),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Column(
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                color: AppColors.success,
                                shape: BoxShape.circle,
                              ),
                            ),
                            Container(
                              width: 1.5,
                              height: 18,
                              margin: const EdgeInsets.symmetric(vertical: 3),
                              color: isDark
                                  ? AppColors.borderDark
                                  : AppColors.borderLight,
                            ),
                            const Icon(
                              Icons.location_on_rounded,
                              size: 12,
                              color: AppColors.danger,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              trip.pickup,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 9),
                            Text(
                              trip.drop,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          AnimatedFare(
                            amount: trip.fare,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: trip.status == RideStatus.cancelled
                                  ? theme.textTheme.bodySmall?.color
                                  : null,
                              decoration: trip.status == RideStatus.cancelled
                                  ? TextDecoration.lineThrough
                                  : null,
                            ),
                          ),
                          if (trip.discount > 0)
                            Text(
                              'Saved ₹${trip.discount.toInt()}',
                              style: const TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.success,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                  if (isActive) ...[
                    const SizedBox(height: 12),
                    DriverTracker(
                      progress: trip.status.progress,
                      rideType: trip.rideType,
                      status: trip.status,
                    ),
                  ],
                  const SizedBox(height: 10),
                  Divider(
                    height: 1,
                    color: isDark ? AppColors.borderDark : AppColors.borderLight,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      _metaTag(
                        Icons.straighten_rounded,
                        '${trip.distanceKm.toStringAsFixed(1)} km',
                        theme,
                      ),
                      const SizedBox(width: 10),
                      _metaTag(
                        trip.paymentMethod.icon,
                        trip.paymentMethod.label,
                        theme,
                      ),
                      if (trip.rating != null) ...[
                        const SizedBox(width: 10),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.star_rounded,
                                size: 13, color: AppColors.accent),
                            const SizedBox(width: 2),
                            Text(
                              '${trip.rating}',
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ],
                      const Spacer(),
                      if (onRebook != null)
                        _smallIconBtn(
                          tooltip: 'Rebook',
                          icon: Icons.replay_rounded,
                          color: AppColors.primary,
                          onTap: () => onRebook!(trip),
                        ),
                      if (trip.status != RideStatus.completed &&
                          trip.status != RideStatus.cancelled)
                        _smallIconBtn(
                          tooltip: 'Edit',
                          icon: Icons.edit_outlined,
                          color: AppColors.secondary,
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => AddTripScreen(editTrip: trip),
                              ),
                            );
                          },
                        ),
                      _smallIconBtn(
                        tooltip: 'Delete',
                        icon: Icons.delete_outline_rounded,
                        color: AppColors.danger,
                        onTap: () {
                          final deleted = trip;
                          ref.read(tripProvider.notifier).deleteTrip(trip.id);
                          ScaffoldMessenger.of(context)
                            ..hideCurrentSnackBar()
                            ..showSnackBar(
                              SnackBar(
                                content:
                                    Text('Deleted "${deleted.drop}" ride'),
                                action: SnackBarAction(
                                  label: 'UNDO',
                                  textColor: AppColors.primaryLight,
                                  onPressed: () {
                                    ref
                                        .read(tripProvider.notifier)
                                        .restoreTrip(deleted);
                                  },
                                ),
                              ),
                            );
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _metaTag(IconData icon, String label, ThemeData theme) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: theme.textTheme.bodySmall?.color),
        const SizedBox(width: 4),
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _smallIconBtn({
    required String tooltip,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return IconButton(
      tooltip: tooltip,
      visualDensity: VisualDensity.compact,
      padding: const EdgeInsets.all(6),
      constraints: const BoxConstraints(),
      icon: Icon(icon, size: 18, color: color),
      onPressed: onTap,
    );
  }
}
