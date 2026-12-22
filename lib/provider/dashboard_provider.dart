import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/ride_type.dart';
import '../models/trip_model.dart';
import 'trip_provider.dart';

class DaySpend {
  final DateTime day;
  final double amount;
  final int count;

  const DaySpend({
    required this.day,
    required this.amount,
    required this.count,
  });
}

class DashboardStats {
  final int totalTrips;
  final int activeTripsCount;
  final int cancelledTripsCount;
  final double totalAmount;
  final double monthlyAmount;
  final double totalSavings;
  final double totalDistanceKm;
  final double averageFare;
  final double averageRating;
  final List<Trip> completedTrips;
  final List<Trip> activeTrips;
  final List<Trip> recentTrips;
  final Map<RideType, int> countByType;
  final Map<RideType, double> spendByType;
  final List<DaySpend> weeklySpend;

  const DashboardStats({
    required this.totalTrips,
    required this.activeTripsCount,
    required this.cancelledTripsCount,
    required this.totalAmount,
    required this.monthlyAmount,
    required this.totalSavings,
    required this.totalDistanceKm,
    required this.averageFare,
    required this.averageRating,
    required this.completedTrips,
    required this.activeTrips,
    required this.recentTrips,
    required this.countByType,
    required this.spendByType,
    required this.weeklySpend,
  });
}

final dashboardProvider = Provider<DashboardStats>((ref) {
  final trips = ref.watch(tripProvider);
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);

  final sorted = [...trips]..sort((a, b) => b.dateTime.compareTo(a.dateTime));
  final completed =
      sorted.where((t) => t.status == RideStatus.completed).toList();
  final active = sorted.where((t) => t.status.isActive).toList();
  final cancelledCount =
      sorted.where((t) => t.status == RideStatus.cancelled).length;

  final totalAmount = completed.fold<double>(0, (s, t) => s + t.fare);
  final monthlyAmount = sorted
      .where((t) =>
          t.status != RideStatus.cancelled &&
          t.dateTime.year == now.year &&
          t.dateTime.month == now.month)
      .fold<double>(0, (s, t) => s + t.fare);
  final totalSavings = completed.fold<double>(0, (s, t) => s + t.discount);
  final totalDistanceKm =
      completed.fold<double>(0, (s, t) => s + t.distanceKm);

  final ratedTrips = completed.where((t) => t.rating != null).toList();
  final avgRating = ratedTrips.isEmpty
      ? 0.0
      : ratedTrips.fold<double>(0, (s, t) => s + t.rating!) / ratedTrips.length;

  final countByType = <RideType, int>{};
  final spendByType = <RideType, double>{};
  for (final t in completed) {
    countByType[t.rideType] = (countByType[t.rideType] ?? 0) + 1;
    spendByType[t.rideType] = (spendByType[t.rideType] ?? 0) + t.fare;
  }

  // Last 7 days spend (oldest -> newest)
  final weeklySpend = <DaySpend>[];
  for (int i = 6; i >= 0; i--) {
    final day = today.subtract(Duration(days: i));
    final dayTrips = completed.where((t) =>
        t.dateTime.year == day.year &&
        t.dateTime.month == day.month &&
        t.dateTime.day == day.day);
    weeklySpend.add(DaySpend(
      day: day,
      amount: dayTrips.fold<double>(0, (s, t) => s + t.fare),
      count: dayTrips.length,
    ));
  }

  return DashboardStats(
    totalTrips: completed.length,
    activeTripsCount: active.length,
    cancelledTripsCount: cancelledCount,
    totalAmount: totalAmount,
    monthlyAmount: monthlyAmount,
    totalSavings: totalSavings,
    totalDistanceKm: totalDistanceKm,
    averageFare: completed.isEmpty ? 0 : totalAmount / completed.length,
    averageRating: avgRating,
    completedTrips: completed,
    activeTrips: active,
    recentTrips: sorted.take(5).toList(),
    countByType: countByType,
    spendByType: spendByType,
    weeklySpend: weeklySpend,
  );
});
