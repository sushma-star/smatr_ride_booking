import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/colors.dart';
import '../../models/ride_type.dart';
import '../../models/saved_place.dart';
import '../../models/trip_model.dart';
import '../../provider/budget_provider.dart';
import '../../provider/dashboard_provider.dart';
import '../../provider/places_provider.dart';
import '../../provider/theme_provider.dart';
import '../../provider/trip_provider.dart';
import '../../utils/csv_export.dart';
import '../../widgets/animated_fare.dart';
import '../../widgets/driver_tracker.dart';
import '../../widgets/monthly_budget_card.dart';
import '../../widgets/ride_status_chip.dart';
import '../booking/live_booking_screen.dart';
import '../trips/trip_tile.dart';
import 'trip_chart.dart';

class DashboardScreen extends ConsumerWidget {
  final ValueChanged<int>? onNavigateTab;
  final void Function({RideType? rideType, String? drop})? onQuickBook;

  const DashboardScreen({
    super.key,
    this.onNavigateTab,
    this.onQuickBook,
  });

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = ref.watch(dashboardProvider);
    final budget = ref.watch(budgetProvider);
    final savedPlaces = ref.watch(savedPlacesProvider);
    final allTrips = ref.watch(tripProvider);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${_greeting()} 👋',
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
                fontSize: 12.5,
              ),
            ),
            const Text(
              'Smart Ride',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.4,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Export CSV',
            onPressed: () => exportTrips(context, allTrips),
            icon: const Icon(Icons.file_download_outlined),
          ),
          IconButton(
            tooltip: isDark ? 'Switch to Light Mode' : 'Switch to Dark Mode',
            icon: Icon(
              isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
            ),
            onPressed: () => ref.read(themeProvider.notifier).toggleTheme(),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          _heroOverviewCard(context, stats, budget, isDark),
          if (stats.activeTrips.isNotEmpty) ...[
            const SizedBox(height: 14),
            _activeRideBanner(context, stats.activeTrips.first, isDark),
          ],
          if (budget.isLimitExceeded) ...[
            const SizedBox(height: 14),
            _budgetWarningBanner(context, isDark),
          ],
          const SizedBox(height: 20),
          _sectionHeader(
            context,
            'Quick Book',
            subtitle: 'Tap a ride type to estimate & book',
          ),
          const SizedBox(height: 10),
          _quickBookRow(context, isDark),
          if (savedPlaces.isNotEmpty) ...[
            const SizedBox(height: 18),
            _sectionHeader(context, 'Saved Places'),
            const SizedBox(height: 10),
            _savedPlacesStrip(context, savedPlaces, isDark),
          ],
          const SizedBox(height: 20),
          TripChart(trips: stats.completedTrips),
          const SizedBox(height: 16),
          MonthlyBudgetCard(
            onManageTap:
                onNavigateTab != null ? () => onNavigateTab!(3) : null,
            onEditRideType:
                onNavigateTab != null ? (_) => onNavigateTab!(3) : null,
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: _sectionHeader(
                  context,
                  'Recent Rides',
                  subtitle: stats.recentTrips.isEmpty
                      ? null
                      : '${allTrips.length} total recorded',
                ),
              ),
              if (allTrips.isNotEmpty && onNavigateTab != null)
                TextButton(
                  onPressed: () => onNavigateTab!(2),
                  child: const Text('See All'),
                ),
            ],
          ),
          const SizedBox(height: 8),
          if (stats.recentTrips.isEmpty)
            _emptyRidesCard(context, ref, isDark)
          else
            ...List.generate(
              stats.recentTrips.length,
              (index) => TripTile(
                trip: stats.recentTrips[index],
                index: index,
                onRebook: onQuickBook != null
                    ? (t) => onQuickBook!(rideType: t.rideType, drop: t.drop)
                    : null,
              ),
            ),
        ],
      ),
    );
  }

  Widget _heroOverviewCard(
    BuildContext context,
    DashboardStats stats,
    BudgetState budget,
    bool isDark,
  ) {
    final fmt = NumberFormat('#,##0', 'en_IN');

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient:
            isDark ? AppColors.heroGradientDark : AppColors.heroGradient,
        borderRadius: BorderRadius.circular(26),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: isDark ? 0.35 : 0.28),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.auto_graph_rounded,
                        size: 14, color: Colors.white),
                    const SizedBox(width: 6),
                    Text(
                      DateFormat('MMM yyyy').format(DateTime.now()),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              if (stats.totalSavings > 0)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppColors.success.withValues(alpha: 0.28),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                        color: Colors.white.withValues(alpha: 0.25)),
                  ),
                  child: Text(
                    'Saved ₹${fmt.format(stats.totalSavings.round())}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 11.5,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 18),
          const Text(
            'Total Completed Spend',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          AnimatedFare(
            amount: stats.totalAmount,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 34,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.8,
            ),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                _heroMetric('Trips', '${stats.totalTrips}'),
                _heroDivider(),
                _heroMetric(
                  'Distance',
                  '${stats.totalDistanceKm.toStringAsFixed(0)} km',
                ),
                _heroDivider(),
                _heroMetric(
                  'Rating',
                  stats.averageRating > 0
                      ? '${stats.averageRating.toStringAsFixed(1)} ★'
                      : '—',
                ),
                _heroDivider(),
                _heroMetric(
                  'Left',
                  '₹${fmt.format(budget.totalRemaining.clamp(0, 9999999).round())}',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _heroMetric(String label, String value) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: 14,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _heroDivider() => Container(
        height: 24,
        width: 1,
        color: Colors.white.withValues(alpha: 0.2),
      );

  Widget _activeRideBanner(BuildContext context, Trip trip, bool isDark) {
    return Material(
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
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: trip.status.color.withValues(alpha: 0.55),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: trip.status.color.withValues(alpha: 0.14),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  RideStatusChip(status: trip.status, compact: true),
                  const Spacer(),
                  const Text(
                    'Track Live',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded,
                      size: 18, color: AppColors.primary),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                '${trip.pickup} → ${trip.drop}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 14.5,
                ),
              ),
              const SizedBox(height: 10),
              DriverTracker(
                progress: trip.status.progress,
                rideType: trip.rideType,
                status: trip.status,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _budgetWarningBanner(BuildContext context, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.danger.withValues(alpha: isDark ? 0.16 : 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.danger.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          const Icon(Icons.warning_amber_rounded, color: AppColors.danger),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'One or more ride budgets exceeded this month.',
              style: TextStyle(
                color: AppColors.danger,
                fontWeight: FontWeight.w700,
                fontSize: 12.5,
              ),
            ),
          ),
          if (onNavigateTab != null)
            TextButton(
              onPressed: () => onNavigateTab!(3),
              child: const Text(
                'Adjust',
                style: TextStyle(
                  color: AppColors.danger,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _quickBookRow(BuildContext context, bool isDark) {
    return SizedBox(
      height: 118,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: RideType.values.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final type = RideType.values[index];
          return Material(
            color: isDark ? AppColors.cardDark : Colors.white,
            borderRadius: BorderRadius.circular(18),
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () => onQuickBook?.call(rideType: type),
              child: Container(
                width: 108,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: isDark
                        ? AppColors.borderDark
                        : AppColors.borderLight,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(7),
                          decoration: BoxDecoration(
                            color: type.color
                                .withValues(alpha: isDark ? 0.22 : 0.12),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(type.icon, size: 18, color: type.color),
                        ),
                        Text(
                          '${type.etaMinutes}m',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: Theme.of(context).textTheme.bodySmall?.color,
                          ),
                        ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          type.label,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 12.5,
                          ),
                        ),
                        Text(
                          'From ₹${type.baseFare.toInt()}',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: type.color,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _savedPlacesStrip(
    BuildContext context,
    List<SavedPlace> places,
    bool isDark,
  ) {
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: places.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, idx) {
          final place = places[idx];
          return ActionChip(
            avatar: Icon(
              place.iconType.icon,
              size: 16,
              color: AppColors.primary,
            ),
            label: Text(
              place.label,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
            ),
            backgroundColor: isDark ? AppColors.cardDark : Colors.white,
            side: BorderSide(
              color: isDark ? AppColors.borderDark : AppColors.borderLight,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            onPressed: () => onQuickBook?.call(drop: place.address),
          );
        },
      ),
    );
  }

  Widget _emptyRidesCard(BuildContext context, WidgetRef ref, bool isDark) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: isDark ? 0.2 : 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.local_taxi_rounded,
                size: 36,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Ready for your first ride?',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 6),
            Text(
              'Book a simulated ride with live driver tracking, or load sample trips to explore analytics.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      await ref.read(tripProvider.notifier).loadDemoTrips();
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Loaded 6 sample trips!'),
                        ),
                      );
                    },
                    icon: const Icon(Icons.auto_awesome_rounded, size: 17),
                    label: const Text('Sample Data'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => onQuickBook?.call(),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Book Ride'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionHeader(BuildContext context, String title,
      {String? subtitle}) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: theme.textTheme.titleMedium?.copyWith(
            fontSize: 17,
            fontWeight: FontWeight.w800,
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 1),
          Text(subtitle, style: theme.textTheme.bodySmall),
        ],
      ],
    );
  }
}
