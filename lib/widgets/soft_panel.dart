import 'package:flutter/material.dart';

import '../config/colors.dart';

/// Reusable elevated content container with the app's 16dp card radius.
class SoftPanel extends StatelessWidget {
  const SoftPanel(
      {super.key,
      required this.child,
      this.padding = const EdgeInsets.all(ZhishiSpacing.md),
      this.onTap});

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final panel = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(ZhishiRadii.card),
        border: Border.all(color: ZhishiColors.line),
        boxShadow: [
          BoxShadow(
            color: ZhishiColors.primary.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: child,
    );
    if (onTap == null) return panel;
    return GestureDetector(
      onTap: onTap,
      child: panel,
    );
  }
}
