import 'package:flutter/material.dart';

import '../config/colors.dart';

/// Compact statistic card used on dashboard and analytics screens.
class MetricTile extends StatelessWidget {
  const MetricTile(
      {super.key,
      required this.icon,
      required this.label,
      required this.value,
      required this.color});

  final IconData icon;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(ZhishiSpacing.md),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(ZhishiRadii.card),
        border: Border.all(color: color.withValues(alpha: 0.16)),
        boxShadow: [
          BoxShadow(
              color: color.withValues(alpha: 0.04),
              blurRadius: 10,
              offset: const Offset(0, 5))
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(ZhishiRadii.button)),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(height: ZhishiSpacing.sm),
          Text(value,
              style: theme.textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w900, color: color)),
          const SizedBox(height: ZhishiSpacing.xxs),
          Text(label,
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: ZhishiColors.auxiliary)),
        ],
      ),
    );
  }
}
