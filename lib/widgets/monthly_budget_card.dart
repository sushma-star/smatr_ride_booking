import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../core/colors.dart';
import '../models/ride_type.dart';
import '../provider/budget_provider.dart';

class MonthlyBudgetCard extends ConsumerWidget {
  final VoidCallback? onManageTap;
  final ValueChanged<RideType>? onEditRideType;

  const MonthlyBudgetCard({
    super.key,
    this.onManageTap,
    this.onEditRideType,
  });

  static final NumberFormat _fmt = NumberFormat('#,##0', 'en_IN');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final budget = ref.watch(budgetProvider);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final remaining = budget.totalRemaining;
    final isOverTotal = remaining < 0;
    final overallRatio = budget.overallUsagePercent.clamp(0.0, 1.0);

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
                        'Monthly Ride Budget',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        DateFormat('MMMM yyyy').format(DateTime.now()),
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                if (onManageTap != null)
                  TextButton.icon(
                    onPressed: onManageTap,
                    icon: const Icon(Icons.tune_rounded, size: 16),
                    label: const Text('Manage'),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: overallRatio,
                minHeight: 8,
                backgroundColor: isDark
                    ? Colors.white.withValues(alpha: 0.08)
                    : Colors.black.withValues(alpha: 0.06),
                valueColor: AlwaysStoppedAnimation<Color>(
                  isOverTotal
                      ? AppColors.danger
                      : overallRatio >= 0.8
                          ? AppColors.warning
                          : AppColors.primary,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    '₹${_fmt.format(budget.totalSpent.round())} of ₹${_fmt.format(budget.totalLimit.round())}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  isOverTotal
                      ? 'Over by ₹${_fmt.format(remaining.abs().round())}'
                      : '₹${_fmt.format(remaining.round())} left',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: isOverTotal ? AppColors.danger : AppColors.success,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            GridView.count(
              crossAxisCount: 2,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 1.55,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              children: RideType.values.map((type) {
                final spent = budget.spentFor(type);
                final limit = budget.limitFor(type);
                final isOver = budget.isLimitExceededFor(type);
                final isNear = budget.isNearLimitFor(type);
                final ratio = budget.usagePercent(type).clamp(0.0, 1.0);

                final accent = isOver
                    ? AppColors.danger
                    : isNear
                        ? AppColors.warning
                        : type.color;

                final tileBg = isOver
                    ? AppColors.danger.withValues(alpha: isDark ? 0.16 : 0.08)
                    : isDark
                        ? AppColors.surfaceDark
                        : AppColors.surfaceLight;

                return Material(
                  color: tileBg,
                  borderRadius: BorderRadius.circular(16),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: onEditRideType != null
                        ? () => onEditRideType!(type)
                        : null,
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isOver
                              ? AppColors.danger.withValues(alpha: 0.45)
                              : Colors.transparent,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: accent.withValues(alpha: isDark ? 0.24 : 0.14),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Icon(type.icon, size: 16, color: accent),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  type.label,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: theme.textTheme.bodyLarge?.color,
                                    letterSpacing: 0.3,
                                  ),
                                ),
                              ),
                              if (isOver)
                                const Icon(
                                  Icons.error_rounded,
                                  size: 16,
                                  color: AppColors.danger,
                                ),
                            ],
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '₹${_fmt.format(spent.round())} / ₹${_fmt.format(limit.round())}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: isOver
                                      ? AppColors.danger
                                      : theme.textTheme.bodyLarge?.color,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 5),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(999),
                                child: LinearProgressIndicator(
                                  value: ratio,
                                  minHeight: 5,
                                  backgroundColor: isDark
                                      ? Colors.white.withValues(alpha: 0.1)
                                      : Colors.black.withValues(alpha: 0.08),
                                  valueColor:
                                      AlwaysStoppedAnimation<Color>(accent),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }
}
