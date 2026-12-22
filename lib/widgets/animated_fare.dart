import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class AnimatedFare extends StatelessWidget {
  final double amount;
  final TextStyle? style;
  final String prefix;
  final Duration duration;

  const AnimatedFare({
    super.key,
    required this.amount,
    this.style,
    this.prefix = '₹',
    this.duration = const Duration(milliseconds: 550),
  });

  static final NumberFormat _inrFormat = NumberFormat('#,##0', 'en_IN');

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: amount * 0.6, end: amount),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (_, value, _) => Text(
        '$prefix${_inrFormat.format(value.round())}',
        style: (style ?? const TextStyle(fontWeight: FontWeight.w800)).copyWith(
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}
