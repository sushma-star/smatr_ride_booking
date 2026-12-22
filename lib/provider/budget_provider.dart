import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/ride_type.dart';
import '../models/trip_model.dart';
import '../services/storage_service.dart';
import 'trip_provider.dart';

class BudgetState {
  final Map<RideType, double> limits;
  final Map<RideType, double> spent;

  const BudgetState({
    required this.limits,
    required this.spent,
  });

  double get totalSpent => spent.values.fold(0.0, (a, b) => a + b);

  double get totalLimit => limits.values.fold(0.0, (a, b) => a + b);

  double get totalRemaining => totalLimit - totalSpent;

  double get overallUsagePercent =>
      totalLimit <= 0 ? 0 : (totalSpent / totalLimit).clamp(0.0, 1.5);

  bool get isLimitExceeded =>
      totalSpent > totalLimit ||
      RideType.values.any((t) => isLimitExceededFor(t));

  bool isLimitExceededFor(RideType type) {
    final spentAmount = spent[type] ?? 0;
    final limit = limits[type] ?? 0;
    return limit > 0 && spentAmount >= limit;
  }

  bool isNearLimitFor(RideType type) {
    final ratio = usagePercent(type);
    return ratio >= 0.8 && ratio < 1.0;
  }

  double spentFor(RideType type) => spent[type] ?? 0;

  double limitFor(RideType type) => limits[type] ?? 0;

  double remainingFor(RideType type) => limitFor(type) - spentFor(type);

  double usagePercent(RideType type) {
    final limit = limitFor(type);
    if (limit <= 0) return 0;
    return (spentFor(type) / limit).clamp(0.0, 1.5);
  }
}

final budgetLimitsProvider =
    NotifierProvider<BudgetLimitsNotifier, Map<RideType, double>>(
  BudgetLimitsNotifier.new,
);

class BudgetLimitsNotifier extends Notifier<Map<RideType, double>> {
  @override
  Map<RideType, double> build() {
    return StorageService.loadBudgetLimits();
  }

  Future<void> setLimit(RideType type, double newLimit) async {
    final sanitized = newLimit.clamp(0.0, 1000000.0).toDouble();
    final updated = {...state, type: sanitized};
    state = updated;
    await StorageService.saveBudgetLimits(updated);
  }

  Future<void> setAllLimits(Map<RideType, double> newLimits) async {
    state = Map<RideType, double>.from(newLimits);
    await StorageService.saveBudgetLimits(state);
  }
}

/// Reactive monthly budget computed directly from trips (never drifts!).
final budgetProvider = Provider<BudgetState>((ref) {
  final limits = ref.watch(budgetLimitsProvider);
  final trips = ref.watch(tripProvider);
  final now = DateTime.now();

  final spent = <RideType, double>{};
  for (final t in trips) {
    if (t.status == RideStatus.cancelled) continue;
    if (t.dateTime.year == now.year && t.dateTime.month == now.month) {
      spent[t.rideType] = (spent[t.rideType] ?? 0) + t.fare;
    }
  }

  return BudgetState(limits: limits, spent: spent);
});
