import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/colors.dart';
import '../../models/ride_type.dart';
import '../../models/trip_model.dart';

class TripChart extends StatefulWidget {
  final List<Trip> trips;
  const TripChart({super.key, required this.trips});

  @override
  State<TripChart> createState() => _TripChartState();
}

class _TripChartState extends State<TripChart> {
  bool _showSpend = false;
  int _touchedIndex = -1;

  static final NumberFormat _fmt = NumberFormat('#,##0', 'en_IN');

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    if (widget.trips.isEmpty) return _emptyState(theme, isDark);

    final countMap = <RideType, int>{};
    final spendMap = <RideType, double>{};
    for (final t in widget.trips) {
      countMap[t.rideType] = (countMap[t.rideType] ?? 0) + 1;
      spendMap[t.rideType] = (spendMap[t.rideType] ?? 0) + t.fare;
    }

    final activeTypes = RideType.values
        .where((t) => (countMap[t] ?? 0) > 0)
        .toList();
    final totalCount = widget.trips.length;
    final totalSpend = spendMap.values.fold<double>(0, (a, b) => a + b);
    final totalValue = _showSpend ? totalSpend : totalCount.toDouble();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Ride Breakdown',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _showSpend ? 'Spending by ride type' : 'Trips by ride type',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: isDark
                        ? AppColors.surfaceDark
                        : AppColors.surfaceLight,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _togglePill('Trips', !_showSpend, () {
                        setState(() {
                          _showSpend = false;
                          _touchedIndex = -1;
                        });
                      }),
                      _togglePill('Spend', _showSpend, () {
                        setState(() {
                          _showSpend = true;
                          _touchedIndex = -1;
                        });
                      }),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                SizedBox(
                  width: 146,
                  height: 146,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      PieChart(
                        PieChartData(
                          sectionsSpace: 3,
                          centerSpaceRadius: 46,
                          pieTouchData: PieTouchData(
                            touchCallback: (event, response) {
                              if (!event.isInterestedForInteractions ||
                                  response == null ||
                                  response.touchedSection == null) {
                                if (_touchedIndex != -1) {
                                  setState(() => _touchedIndex = -1);
                                }
                                return;
                              }
                              setState(() {
                                _touchedIndex = response
                                    .touchedSection!.touchedSectionIndex;
                              });
                            },
                          ),
                          sections: List.generate(activeTypes.length, (idx) {
                            final type = activeTypes[idx];
                            final raw = _showSpend
                                ? (spendMap[type] ?? 0)
                                : (countMap[type] ?? 0).toDouble();
                            final percent = totalValue > 0
                                ? ((raw / totalValue) * 100).round()
                                : 0;
                            final isTouched = idx == _touchedIndex;
                            return PieChartSectionData(
                              value: raw,
                              color: type.color,
                              radius: isTouched ? 30 : 24,
                              title: percent >= 12 ? '$percent%' : '',
                              titleStyle: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            );
                          }),
                        ),
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _touchedIndex >= 0 &&
                                    _touchedIndex < activeTypes.length
                                ? activeTypes[_touchedIndex].label
                                : 'TOTAL',
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.6,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _centerValue(
                              activeTypes,
                              countMap,
                              spendMap,
                              totalCount,
                              totalSpend,
                            ),
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 18),
                Expanded(
                  child: Column(
                    children: activeTypes.map((type) {
                      final count = countMap[type] ?? 0;
                      final spend = spendMap[type] ?? 0;
                      final percent = totalValue > 0
                          ? (((_showSpend ? spend : count) / totalValue) * 100)
                              .round()
                          : 0;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Row(
                          children: [
                            Container(
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(
                                color: type.color,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Icon(type.icon, size: 15, color: type.color),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                type.label,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12.5,
                                ),
                              ),
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  _showSpend
                                      ? '₹${_fmt.format(spend.round())}'
                                      : '$count',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 12.5,
                                    fontFeatures: [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                                Text(
                                  '$percent%',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    fontSize: 10.5,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _centerValue(
    List<RideType> activeTypes,
    Map<RideType, int> countMap,
    Map<RideType, double> spendMap,
    int totalCount,
    double totalSpend,
  ) {
    if (_touchedIndex >= 0 && _touchedIndex < activeTypes.length) {
      final type = activeTypes[_touchedIndex];
      return _showSpend
          ? '₹${_fmt.format((spendMap[type] ?? 0).round())}'
          : '${countMap[type] ?? 0}';
    }
    return _showSpend ? '₹${_fmt.format(totalSpend.round())}' : '$totalCount';
  }

  Widget _togglePill(String label, bool active, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: active ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: active
                ? Colors.white
                : Theme.of(context).textTheme.bodySmall?.color,
          ),
        ),
      ),
    );
  }

  Widget _emptyState(ThemeData theme, bool isDark) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: isDark ? 0.2 : 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.pie_chart_outline_rounded,
                size: 32,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'No completed trips yet',
              style: theme.textTheme.titleMedium?.copyWith(fontSize: 15),
            ),
            const SizedBox(height: 4),
            Text(
              'Complete a ride to unlock ride-type analytics.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
