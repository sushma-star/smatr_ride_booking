import 'dart:ui' show PathMetric;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/colors.dart';
import '../../core/constant.dart';
import '../../models/ride_type.dart';
import '../../models/trip_model.dart';
import '../../provider/trip_provider.dart';
import '../../utils/csv_export.dart';
import '../../widgets/ride_status_chip.dart';

class LiveBookingScreen extends ConsumerWidget {
  final String tripId;
  const LiveBookingScreen({super.key, required this.tripId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trips = ref.watch(tripProvider);
    final trip = trips.where((t) => t.id == tripId).firstOrNull;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    if (trip == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Ride Details')),
        body: const Center(child: Text('This trip is no longer available.')),
      );
    }

    final driver =
        trip.driver ?? AppConstants.pickDriver(trip.rideType, trip.id);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          trip.status.isActive ? 'Live Tracking' : 'Ride Summary',
        ),
        actions: [
          IconButton(
            tooltip: 'Share Receipt',
            icon: const Icon(Icons.share_outlined),
            onPressed: () => shareTripReceipt(context, trip),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          _routeMapCard(trip, isDark),
          const SizedBox(height: 16),
          _statusHeaderCard(context, trip, isDark),
          const SizedBox(height: 14),
          if (trip.status != RideStatus.requested)
            _driverCard(context, trip, driver, isDark),
          if (trip.status != RideStatus.requested) const SizedBox(height: 14),
          _timelineCard(context, trip, isDark),
          const SizedBox(height: 14),
          _fareSummaryCard(context, trip, isDark),
          if (trip.status == RideStatus.completed) ...[
            const SizedBox(height: 14),
            _ratingCard(context, ref, trip, isDark),
          ],
          if (trip.status.isActive) ...[
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _confirmCancel(context, ref, trip),
                    icon: const Icon(Icons.close_rounded,
                        color: AppColors.danger),
                    label: const Text(
                      'Cancel Ride',
                      style: TextStyle(color: AppColors.danger),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppColors.danger),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _advanceStatus(ref, trip),
                    icon: const Icon(Icons.fast_forward_rounded, size: 18),
                    label: Text(
                      trip.status == RideStatus.started
                          ? 'Complete Now'
                          : 'Next Step',
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  void _advanceStatus(WidgetRef ref, Trip trip) {
    final next = switch (trip.status) {
      RideStatus.requested => RideStatus.driverAssigned,
      RideStatus.driverAssigned => RideStatus.started,
      RideStatus.started => RideStatus.completed,
      _ => trip.status,
    };
    ref.read(tripProvider.notifier).updateStatus(trip.id, next);
  }

  void _confirmCancel(BuildContext context, WidgetRef ref, Trip trip) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancel this ride?'),
        content: const Text(
          'Your simulated ride will be marked as cancelled and excluded from monthly budget spending.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Keep Ride'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () {
              ref.read(tripProvider.notifier).cancelTrip(trip.id);
              Navigator.pop(ctx);
            },
            child: const Text('Cancel Ride'),
          ),
        ],
      ),
    );
  }

  Widget _routeMapCard(Trip trip, bool isDark) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: Container(
        height: 215,
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF0F172A) : const Color(0xFFE8F0FE),
          border: Border.all(
            color: isDark ? AppColors.borderDark : AppColors.borderLight,
          ),
          borderRadius: BorderRadius.circular(24),
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: _RouteMapPainter(
                  progress: trip.status.progress,
                  isDark: isDark,
                  routeColor: trip.status.color,
                  vehicleColor: trip.rideType.color,
                ),
              ),
            ),
            Positioned(
              top: 14,
              left: 14,
              child: RideStatusChip(status: trip.status),
            ),
            if (trip.status.isActive)
              Positioned(
                top: 14,
                right: 14,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: isDark
                        ? AppColors.cardDark.withValues(alpha: 0.92)
                        : Colors.white.withValues(alpha: 0.95),
                    borderRadius: BorderRadius.circular(999),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.1),
                        blurRadius: 10,
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.timer_outlined,
                          size: 14, color: AppColors.primary),
                      const SizedBox(width: 4),
                      Text(
                        trip.status == RideStatus.started
                            ? '${(trip.distanceKm * 1.4).round()} min left'
                            : 'ETA ${trip.rideType.etaMinutes} min',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            Positioned(
              left: 14,
              right: 14,
              bottom: 12,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                decoration: BoxDecoration(
                  color: isDark
                      ? AppColors.cardDark.withValues(alpha: 0.94)
                      : Colors.white.withValues(alpha: 0.95),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Icon(trip.rideType.icon,
                        size: 18, color: trip.rideType.color),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${trip.pickup} → ${trip.drop}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 12.5,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${trip.distanceKm.toStringAsFixed(1)} km',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statusHeaderCard(BuildContext context, Trip trip, bool isDark) {
    final message = switch (trip.status) {
      RideStatus.requested => 'Looking for the closest available driver...',
      RideStatus.driverAssigned => 'Driver confirmed and heading to pickup!',
      RideStatus.started => 'You are on the way. Sit back and relax!',
      RideStatus.completed => 'Hope you had a smooth ride!',
      RideStatus.cancelled => 'This ride was cancelled.',
    };
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: trip.status.color.withValues(alpha: isDark ? 0.22 : 0.12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                trip.status.icon,
                color: trip.status.color,
                size: 24,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    trip.status.label,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    message,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _driverCard(
    BuildContext context,
    Trip trip,
    DriverInfo driver,
    bool isDark,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            CircleAvatar(
              radius: 26,
              backgroundColor:
                  AppColors.primary.withValues(alpha: isDark ? 0.25 : 0.12),
              child: Text(
                driver.name.isNotEmpty ? driver.name[0] : 'D',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primary,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          driver.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.accent.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.star_rounded,
                                size: 12, color: AppColors.accent),
                            const SizedBox(width: 2),
                            Text(
                              driver.rating.toStringAsFixed(1),
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${driver.vehicleModel} • ${driver.vehicleNumber}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            if (trip.status.isActive) ...[
              IconButton.filledTonal(
                tooltip: 'Call driver',
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Simulated call to ${driver.phone}')),
                  );
                },
                icon: const Icon(Icons.call_rounded, size: 18),
              ),
              const SizedBox(width: 6),
              IconButton.filledTonal(
                tooltip: 'Message driver',
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                        content:
                            Text('Quick message sent to ${driver.name}: "On my way!"')),
                  );
                },
                icon: const Icon(Icons.chat_bubble_rounded, size: 17),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _timelineCard(BuildContext context, Trip trip, bool isDark) {
    final steps = [
      (RideStatus.requested, 'Booking requested'),
      (RideStatus.driverAssigned, 'Driver assigned'),
      (RideStatus.started, 'Trip started'),
      (RideStatus.completed, 'Reached destination'),
    ];
    final currentIdx = trip.status == RideStatus.cancelled
        ? -1
        : steps.indexWhere((s) => s.$1 == trip.status);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Ride Timeline',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
            ),
            const SizedBox(height: 12),
            ...List.generate(steps.length, (i) {
              final done = currentIdx >= i;
              final isCurrent = currentIdx == i;
              final isLast = i == steps.length - 1;
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Column(
                    children: [
                      Container(
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(
                          color: done
                              ? (isCurrent
                                  ? AppColors.primary
                                  : AppColors.success)
                              : (isDark
                                  ? AppColors.surfaceDark
                                  : AppColors.surfaceLight),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          done ? Icons.check_rounded : Icons.circle,
                          size: done ? 13 : 6,
                          color: done ? Colors.white : Colors.grey,
                        ),
                      ),
                      if (!isLast)
                        Container(
                          width: 2,
                          height: 24,
                          color: done && !isCurrent
                              ? AppColors.success
                              : (isDark
                                  ? AppColors.borderDark
                                  : AppColors.borderLight),
                        ),
                    ],
                  ),
                  const SizedBox(width: 12),
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      steps[i].$2,
                      style: TextStyle(
                        fontWeight:
                            isCurrent ? FontWeight.w800 : FontWeight.w600,
                        color: done
                            ? Theme.of(context).textTheme.bodyLarge?.color
                            : Theme.of(context).textTheme.bodySmall?.color,
                      ),
                    ),
                  ),
                ],
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _fareSummaryCard(BuildContext context, Trip trip, bool isDark) {
    final dateStr = DateFormat('dd MMM yyyy • hh:mm a').format(trip.dateTime);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Payment Summary',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
            ),
            const SizedBox(height: 12),
            _row('Ride Type', trip.rideType.title),
            _row('Date & Time', dateStr),
            _row('Payment', trip.paymentMethod.label),
            _row('Base Fare', '₹${(trip.originalFare ?? trip.fare).toInt()}'),
            if (trip.discount > 0)
              _row(
                'Promo (${trip.promoCode ?? 'OFFER'})',
                '-₹${trip.discount.toInt()}',
                valueColor: AppColors.success,
              ),
            const Divider(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Total Fare',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                ),
                Text(
                  '₹${trip.fare.toInt()}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 20,
                    color: AppColors.primary,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(String label, String value, {Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.grey, fontSize: 13)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 13,
                color: valueColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _ratingCard(
    BuildContext context,
    WidgetRef ref,
    Trip trip,
    bool isDark,
  ) {
    final currentRating = trip.rating ?? 0;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Rate Your Ride',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                ),
                if (currentRating > 0)
                  Text(
                    '$currentRating / 5 ★',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      color: AppColors.accent,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(5, (idx) {
                final star = idx + 1;
                final active = star <= currentRating;
                return IconButton(
                  onPressed: () {
                    ref.read(tripProvider.notifier).rateTrip(
                          trip.id,
                          star,
                          reviewNote: trip.reviewNote,
                        );
                  },
                  icon: Icon(
                    active ? Icons.star_rounded : Icons.star_outline_rounded,
                    size: 34,
                    color: active ? AppColors.accent : Colors.grey,
                  ),
                );
              }),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: AppConstants.ratingTags.map((tag) {
                final selected = (trip.reviewNote ?? '').contains(tag);
                return ChoiceChip(
                  label: Text(tag, style: const TextStyle(fontSize: 11.5)),
                  selected: selected,
                  visualDensity: VisualDensity.compact,
                  onSelected: (_) {
                    final note = selected ? null : tag;
                    ref.read(tripProvider.notifier).rateTrip(
                          trip.id,
                          currentRating == 0 ? 5 : currentRating,
                          reviewNote: note,
                        );
                  },
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }
}

class _RouteMapPainter extends CustomPainter {
  final double progress;
  final bool isDark;
  final Color routeColor;
  final Color vehicleColor;

  _RouteMapPainter({
    required this.progress,
    required this.isDark,
    required this.routeColor,
    required this.vehicleColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = (isDark ? Colors.white : AppColors.primary)
          .withValues(alpha: isDark ? 0.05 : 0.08)
      ..strokeWidth = 1;

    for (double x = 0; x < size.width; x += 28) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = 0; y < size.height; y += 28) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    // Subtle city blocks
    final blockPaint = Paint()
      ..color = (isDark ? Colors.white : AppColors.primary)
          .withValues(alpha: isDark ? 0.03 : 0.05);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(26, 52, 64, 42),
        const Radius.circular(8),
      ),
      blockPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(size.width - 110, 44, 78, 50),
        const Radius.circular(8),
      ),
      blockPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(size.width * 0.36, 108, 92, 42),
        const Radius.circular(8),
      ),
      blockPaint,
    );

    final start = Offset(44, size.height - 78);
    final end = Offset(size.width - 44, 62);
    final control1 = Offset(size.width * 0.32, 34);
    final control2 = Offset(size.width * 0.65, size.height - 46);

    final path = Path()
      ..moveTo(start.dx, start.dy)
      ..cubicTo(
        control1.dx,
        control1.dy,
        control2.dx,
        control2.dy,
        end.dx,
        end.dy,
      );

    // Base route track
    final bgPathPaint = Paint()
      ..color = (isDark ? Colors.white : Colors.black).withValues(alpha: 0.14)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(path, bgPathPaint);

    // Completed portion
    final metrics = path.computeMetrics().toList();
    Offset vehiclePos = start;
    if (metrics.isNotEmpty) {
      final PathMetric metric = metrics.first;
      final clamped = progress.clamp(0.0, 1.0);
      final activeLen = metric.length * clamped;
      final activePath = metric.extractPath(0, activeLen);
      final activePaint = Paint()
        ..color = routeColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5.5
        ..strokeCap = StrokeCap.round;
      canvas.drawPath(activePath, activePaint);

      final tangent = metric.getTangentForOffset(activeLen);
      if (tangent != null) vehiclePos = tangent.position;
    }

    // Pickup pin
    canvas.drawCircle(
      start,
      11,
      Paint()..color = AppColors.success.withValues(alpha: 0.25),
    );
    canvas.drawCircle(start, 6, Paint()..color = AppColors.success);
    canvas.drawCircle(start, 2.5, Paint()..color = Colors.white);

    // Drop pin
    canvas.drawCircle(
      end,
      11,
      Paint()..color = AppColors.danger.withValues(alpha: 0.25),
    );
    canvas.drawCircle(end, 6, Paint()..color = AppColors.danger);
    canvas.drawCircle(end, 2.5, Paint()..color = Colors.white);

    // Moving vehicle halo & badge
    canvas.drawCircle(
      vehiclePos,
      16,
      Paint()..color = vehicleColor.withValues(alpha: 0.28),
    );
    canvas.drawCircle(vehiclePos, 10, Paint()..color = vehicleColor);
    canvas.drawCircle(vehiclePos, 4, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant _RouteMapPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.isDark != isDark ||
        oldDelegate.routeColor != routeColor;
  }
}
