import 'package:flutter/material.dart';

import '../config/colors.dart';

/// Labeled Material 3 progress indicator for practice flows.
class ProgressBar extends StatelessWidget {
  const ProgressBar({super.key, required this.value, required this.label});

  final double value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
                child: Text(label,
                    style: theme.textTheme.labelLarge
                        ?.copyWith(fontWeight: FontWeight.w700))),
            Text('${(value.clamp(0, 1) * 100).round()}%',
                style: theme.textTheme.labelMedium
                    ?.copyWith(color: ZhishiColors.auxiliary)),
          ],
        ),
        const SizedBox(height: ZhishiSpacing.xs),
        ClipRRect(
          borderRadius: BorderRadius.circular(ZhishiRadii.pill),
          child:
              LinearProgressIndicator(value: value.clamp(0, 1), minHeight: 8),
        ),
      ],
    );
  }
}
