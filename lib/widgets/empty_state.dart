import 'package:flutter/material.dart';

import '../config/colors.dart';
import 'soft_panel.dart';

/// Friendly empty-state block with a clear next action.
class EmptyState extends StatelessWidget {
  const EmptyState(
      {super.key,
      required this.icon,
      required this.title,
      required this.message,
      this.action});

  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(ZhishiSpacing.xl),
        child: SoftPanel(
          padding: const EdgeInsets.all(ZhishiSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                    color: theme.colorScheme.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(ZhishiRadii.card)),
                child: Icon(icon, size: 32, color: theme.colorScheme.primary),
              ),
              const SizedBox(height: ZhishiSpacing.md),
              Text(title,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineSmall),
              const SizedBox(height: ZhishiSpacing.xs),
              Text(message,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium
                      ?.copyWith(color: ZhishiColors.auxiliary)),
              if (action != null) ...[
                const SizedBox(height: ZhishiSpacing.lg),
                action!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}
