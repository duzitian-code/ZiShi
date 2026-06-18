import 'package:flutter/material.dart';
import 'package:flutter_widget_from_html/flutter_widget_from_html.dart';

import '../config/colors.dart';
import '../models/question.dart';
import 'soft_panel.dart';

/// Displays the current question stem and metadata during practice.
class QuestionCard extends StatelessWidget {
  const QuestionCard(
      {super.key,
      required this.question,
      required this.index,
      required this.total});

  final Question question;
  final int index;
  final int total;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SoftPanel(
      padding: const EdgeInsets.all(ZhishiSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                  child: Text('第 $index / $total 题',
                      style: theme.textTheme.labelLarge?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.w800))),
              _Badge(text: question.type.label),
              const SizedBox(width: ZhishiSpacing.xs),
              _Badge(text: question.difficulty.label),
            ],
          ),
          const SizedBox(height: ZhishiSpacing.md),
          HtmlWidget(
            question.plainStem.isEmpty ? question.content : question.plainStem,
            textStyle: theme.textTheme.bodyLarge
                ?.copyWith(height: 1.5, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

/// Small metadata tag used inside question cards.
class _Badge extends StatelessWidget {
  const _Badge({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    return Container(
      padding: const EdgeInsets.symmetric(
          horizontal: ZhishiSpacing.xs, vertical: ZhishiSpacing.xxs),
      decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(ZhishiRadii.button)),
      child: Text(text,
          style: Theme.of(context)
              .textTheme
              .labelSmall
              ?.copyWith(color: color, fontWeight: FontWeight.w700)),
    );
  }
}
