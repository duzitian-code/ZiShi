import 'package:flutter/material.dart';

import '../app/app_scope.dart';
import '../config/colors.dart';
import '../models/practice_mode.dart';
import '../repositories/question_repository.dart';
import '../widgets/empty_state.dart';
import '../widgets/soft_panel.dart';
import 'practice_page.dart';

/// Pre-practice setup page for mode, question count, and timer options.
class PracticeSetupPage extends StatefulWidget {
  const PracticeSetupPage({super.key, required this.initialMode});

  final PracticeMode initialMode;

  @override
  State<PracticeSetupPage> createState() => _PracticeSetupPageState();
}

class _PracticeSetupPageState extends State<PracticeSetupPage> {
  late PracticeMode _mode;
  late int _count;
  late int _seconds;
  late Future<int> _questionCountFuture;

  @override
  void initState() {
    super.initState();
    _mode = widget.initialMode;
    _questionCountFuture = QuestionRepository.instance.countQuestions();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final settings = AppScope.of(context);
    _count = settings.questionCount;
    _seconds = settings.secondsPerQuestion;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('练习设置')),
      body: FutureBuilder<int>(
        future: _questionCountFuture,
        builder: (context, snapshot) {
          final total = snapshot.data ?? 0;
          if (snapshot.connectionState == ConnectionState.done && total == 0) {
            return EmptyState(
              icon: Icons.library_add_outlined,
              title: '题库还是空的',
              message: '先导入或手动添加题目，再开始练习。',
              action: FilledButton.icon(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.arrow_back),
                label: const Text('返回'),
              ),
            );
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(ZhishiSpacing.lg,
                ZhishiSpacing.sm, ZhishiSpacing.lg, ZhishiSpacing.xl),
            children: [
              SoftPanel(
                padding: const EdgeInsets.all(ZhishiSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('模式', style: theme.textTheme.titleLarge),
                    const SizedBox(height: ZhishiSpacing.sm),
                    Wrap(
                      spacing: ZhishiSpacing.xs,
                      runSpacing: ZhishiSpacing.xs,
                      children: PracticeMode.values.map((mode) {
                        return ChoiceChip(
                          label: Text(mode.label),
                          selected: _mode == mode,
                          onSelected: (_) => setState(() => _mode = mode),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: ZhishiSpacing.md),
              SoftPanel(
                padding: const EdgeInsets.all(ZhishiSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                            child: Text('题目数量',
                                style: theme.textTheme.titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w800))),
                        Text('$_count 题',
                            style: theme.textTheme.titleMedium?.copyWith(
                                color: theme.colorScheme.primary,
                                fontWeight: FontWeight.w800)),
                      ],
                    ),
                    Slider(
                      value: _count.toDouble(),
                      min: 5,
                      max: 100,
                      divisions: 19,
                      label: '$_count',
                      onChanged: (value) =>
                          setState(() => _count = value.round()),
                    ),
                    const SizedBox(height: ZhishiSpacing.sm),
                    Row(
                      children: [
                        Expanded(
                            child: Text('每题时长',
                                style: theme.textTheme.titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w800))),
                        Text('$_seconds 秒',
                            style: theme.textTheme.titleMedium?.copyWith(
                                color: theme.colorScheme.primary,
                                fontWeight: FontWeight.w800)),
                      ],
                    ),
                    Slider(
                      value: _seconds.toDouble(),
                      min: 15,
                      max: 180,
                      divisions: 11,
                      label: '$_seconds',
                      onChanged: (value) =>
                          setState(() => _seconds = value.round()),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: ZhishiSpacing.lg),
              FilledButton.icon(
                onPressed: () async {
                  final settings = AppScope.of(context);
                  await settings.updateQuestionCount(_count);
                  await settings.updateSecondsPerQuestion(_seconds);
                  if (!context.mounted) return;
                  await Navigator.of(context).pushReplacement(
                    MaterialPageRoute(
                      builder: (_) => PracticePage(
                          mode: _mode,
                          questionCount: _count,
                          secondsPerQuestion: _seconds),
                    ),
                  );
                },
                icon: const Icon(Icons.play_arrow_rounded),
                label: Text(_mode == PracticeMode.exam ? '开始考试' : '开始练习'),
              ),
              if (total > 0) ...[
                const SizedBox(height: ZhishiSpacing.sm),
                Text('当前题库共 $total 题',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: ZhishiColors.auxiliary)),
              ],
            ],
          );
        },
      ),
    );
  }
}
