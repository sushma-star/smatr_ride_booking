import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../../core/colors.dart';
import '../../models/ride_type.dart';
import '../../models/saved_place.dart';
import '../../provider/budget_provider.dart';
import '../../provider/dashboard_provider.dart';
import '../../provider/places_provider.dart';
import '../../provider/theme_provider.dart';
import '../../provider/trip_provider.dart';
import '../../utils/csv_export.dart';
import '../../widgets/monthly_budget_card.dart';

class BudgetInsightsScreen extends ConsumerWidget {
  const BudgetInsightsScreen({super.key});

  static final NumberFormat _fmt = NumberFormat('#,##0', 'en_IN');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = ref.watch(dashboardProvider);
    final budget = ref.watch(budgetProvider);
    final places = ref.watch(savedPlacesProvider);
    final allTrips = ref.watch(tripProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Budget & Insights'),
        actions: [
          IconButton(
            tooltip: 'Toggle Theme',
            icon: Icon(
              isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
            ),
            onPressed: () => ref.read(themeProvider.notifier).toggleTheme(),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          _kpiGrid(context, stats, isDark),
          const SizedBox(height: 16),
          _weeklyBarChartCard(context, stats.weeklySpend, isDark),
          const SizedBox(height: 16),
          MonthlyBudgetCard(
            onEditRideType: (type) => _showEditLimitDialog(
              context,
              ref,
              type,
              budget.limitFor(type),
            ),
          ),
          const SizedBox(height: 16),
          _savedPlacesCard(context, ref, places, isDark),
          const SizedBox(height: 16),
          Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
                  child: Text(
                    'App & Data',
                    style: theme.textTheme.titleMedium?.copyWith(fontSize: 15),
                  ),
                ),
                SwitchListTile(
                  secondary: Icon(
                    isDark
                        ? Icons.dark_mode_rounded
                        : Icons.light_mode_rounded,
                    color: AppColors.primary,
                  ),
                  title: const Text('Dark Mode'),
                  subtitle: const Text('Saved automatically on device'),
                  value: isDark,
                  onChanged: (_) =>
                      ref.read(themeProvider.notifier).toggleTheme(),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.file_download_outlined,
                      color: AppColors.secondary),
                  title: const Text('Export Trip History (CSV)'),
                  subtitle: Text('${allTrips.length} trips available'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => exportTrips(context, allTrips),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.auto_awesome_rounded,
                      color: AppColors.success),
                  title: const Text('Load Sample Trips'),
                  subtitle: const Text('Add 6 demo trips to explore charts'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () async {
                    await ref.read(tripProvider.notifier).loadDemoTrips();
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Sample trips added!')),
                    );
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.delete_sweep_rounded,
                      color: AppColors.danger),
                  title: const Text(
                    'Clear All Trip Data',
                    style: TextStyle(color: AppColors.danger),
                  ),
                  onTap: allTrips.isEmpty
                      ? null
                      : () => _confirmClearAll(context, ref),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _kpiGrid(BuildContext context, DashboardStats stats, bool isDark) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 1.75,
      children: [
        _kpiCard(
          context,
          'Avg Fare',
          '₹${_fmt.format(stats.averageFare.round())}',
          Icons.receipt_rounded,
          AppColors.primary,
          isDark,
        ),
        _kpiCard(
          context,
          'Promo Saved',
          '₹${_fmt.format(stats.totalSavings.round())}',
          Icons.savings_rounded,
          AppColors.success,
          isDark,
        ),
        _kpiCard(
          context,
          'Distance',
          '${stats.totalDistanceKm.toStringAsFixed(1)} km',
          Icons.route_rounded,
          AppColors.secondary,
          isDark,
        ),
        _kpiCard(
          context,
          'Cancelled',
          '${stats.cancelledTripsCount}',
          Icons.cancel_outlined,
          AppColors.danger,
          isDark,
        ),
      ],
    );
  }

  Widget _kpiCard(
    BuildContext context,
    String label,
    String value,
    IconData icon,
    Color color,
    bool isDark,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: color.withValues(alpha: isDark ? 0.22 : 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 20, color: color),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                  Text(
                    label,
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(fontSize: 11.5),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _weeklyBarChartCard(
    BuildContext context,
    List<DaySpend> weekly,
    bool isDark,
  ) {
    final maxY = weekly.fold<double>(
      100,
      (m, d) => d.amount > m ? d.amount : m,
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Last 7 Days Spending',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontSize: 16),
            ),
            const SizedBox(height: 2),
            Text(
              'Completed rides per day',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 18),
            SizedBox(
              height: 170,
              child: BarChart(
                BarChartData(
                  maxY: maxY * 1.25,
                  borderData: FlBorderData(show: false),
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    getDrawingHorizontalLine: (_) => FlLine(
                      color: (isDark ? Colors.white : Colors.black)
                          .withValues(alpha: 0.06),
                      strokeWidth: 1,
                    ),
                  ),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 42,
                        getTitlesWidget: (value, meta) {
                          if (value == meta.max) return const SizedBox.shrink();
                          return Text(
                            '₹${value.toInt()}',
                            style: TextStyle(
                              fontSize: 10,
                              color:
                                  Theme.of(context).textTheme.bodySmall?.color,
                            ),
                          );
                        },
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (value, _) {
                          final idx = value.toInt();
                          if (idx < 0 || idx >= weekly.length) {
                            return const SizedBox.shrink();
                          }
                          return Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              DateFormat('E').format(weekly[idx].day),
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.color,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  barTouchData: BarTouchData(
                    touchTooltipData: BarTouchTooltipData(
                      getTooltipItem: (group, groupIndex, rod, rodIndex) {
                        final item = weekly[group.x];
                        return BarTooltipItem(
                          '₹${rod.toY.round()}\n${item.count} ride${item.count == 1 ? '' : 's'}',
                          const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        );
                      },
                    ),
                  ),
                  barGroups: List.generate(weekly.length, (i) {
                    final amt = weekly[i].amount;
                    return BarChartGroupData(
                      x: i,
                      barRods: [
                        BarChartRodData(
                          toY: amt,
                          width: 18,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(8),
                          ),
                          gradient: LinearGradient(
                            begin: Alignment.bottomCenter,
                            end: Alignment.topCenter,
                            colors: [
                              AppColors.primary,
                              amt > 0
                                  ? AppColors.secondary
                                  : AppColors.primary.withValues(alpha: 0.2),
                            ],
                          ),
                        ),
                      ],
                    );
                  }),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _savedPlacesCard(
    BuildContext context,
    WidgetRef ref,
    List<SavedPlace> places,
    bool isDark,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Saved Places',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                  ),
                ),
                TextButton.icon(
                  onPressed: () => _showAddPlaceDialog(context, ref),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Add'),
                ),
              ],
            ),
            if (places.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  'No saved places yet.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              )
            else
              ...places.map((p) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.primary
                            .withValues(alpha: isDark ? 0.2 : 0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        p.iconType.icon,
                        size: 18,
                        color: AppColors.primary,
                      ),
                    ),
                    title: Text(
                      p.label,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                      ),
                    ),
                    subtitle: Text(
                      p.address,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline_rounded,
                          size: 18, color: AppColors.danger),
                      onPressed: () =>
                          ref.read(savedPlacesProvider.notifier).removePlace(p.id),
                    ),
                  )),
          ],
        ),
      ),
    );
  }

  void _showEditLimitDialog(
    BuildContext context,
    WidgetRef ref,
    RideType type,
    double currentLimit,
  ) {
    final ctrl = TextEditingController(text: currentLimit.toInt().toString());
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Edit ${type.label} Monthly Limit'),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Monthly Limit (₹)',
            prefixIcon: Icon(Icons.currency_rupee_rounded),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final value = double.tryParse(ctrl.text.trim());
              if (value != null && value >= 0) {
                ref.read(budgetLimitsProvider.notifier).setLimit(type, value);
              }
              Navigator.pop(ctx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _showAddPlaceDialog(BuildContext context, WidgetRef ref) {
    final labelCtrl = TextEditingController();
    final addressCtrl = TextEditingController();
    var iconType = PlaceIconType.favorite;

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Add Saved Place'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: labelCtrl,
                decoration: const InputDecoration(labelText: 'Label (e.g. Gym)'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: addressCtrl,
                decoration: const InputDecoration(labelText: 'Address'),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: PlaceIconType.values.map((t) {
                  return ChoiceChip(
                    label: Icon(t.icon, size: 16),
                    selected: iconType == t,
                    onSelected: (_) => setState(() => iconType = t),
                  );
                }).toList(),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                if (labelCtrl.text.trim().isEmpty ||
                    addressCtrl.text.trim().isEmpty) {
                  return;
                }
                ref.read(savedPlacesProvider.notifier).addPlace(
                      SavedPlace(
                        id: const Uuid().v4(),
                        label: labelCtrl.text.trim(),
                        address: addressCtrl.text.trim(),
                        iconType: iconType,
                      ),
                    );
                Navigator.pop(ctx);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmClearAll(BuildContext context, WidgetRef ref) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clear all trip history?'),
        content: const Text(
          'This will permanently remove all saved trips from this device.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () {
              ref.read(tripProvider.notifier).clearAllTrips();
              Navigator.pop(ctx);
            },
            child: const Text('Clear All'),
          ),
        ],
      ),
    );
  }
}
