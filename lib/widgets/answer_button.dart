import 'package:flutter/material.dart';

import '../config/colors.dart';

/// Selectable answer option used by single and multiple-choice questions.
class AnswerButton extends StatelessWidget {
  const AnswerButton({
    super.key,
    required this.label,
    required this.text,
    required this.selected,
    required this.onTap,
    this.correct,
  });

  final String label;
  final String text;
  final bool selected;
  final VoidCallback onTap;
  final bool? correct;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final baseColor = correct == null
        ? theme.colorScheme.primary
        : correct == true
            ? ZhishiColors.success
            : ZhishiColors.error;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(ZhishiRadii.card),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(ZhishiSpacing.md),
        decoration: BoxDecoration(
          color: selected || correct != null
              ? baseColor.withValues(alpha: 0.1)
              : Colors.white,
          borderRadius: BorderRadius.circular(ZhishiRadii.card),
          border: Border.all(
              color:
                  selected || correct != null ? baseColor : ZhishiColors.line,
              width: 1.2),
          boxShadow: [
            BoxShadow(
                color: baseColor.withValues(
                    alpha: selected || correct != null ? 0.05 : 0.025),
                blurRadius: 8,
                offset: const Offset(0, 4))
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 32,
              height: 32,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: selected || correct != null
                    ? baseColor
                    : ZhishiColors.primary.withValues(alpha: 0.1),
              ),
              child: Text(label,
                  style: theme.textTheme.labelLarge?.copyWith(
                      color: selected || correct != null
                          ? Colors.white
                          : baseColor,
                      fontWeight: FontWeight.w800)),
            ),
            const SizedBox(width: ZhishiSpacing.sm),
            Expanded(
                child: Text(text,
                    style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight:
                            selected ? FontWeight.w700 : FontWeight.w500))),
          ],
        ),
      ),
    );
  }
}
