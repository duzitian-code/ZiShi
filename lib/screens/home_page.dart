import 'package:flutter/material.dart';

import '../config/colors.dart';
import '../models/practice_mode.dart';
import '../models/study_stats.dart';
import '../repositories/question_repository.dart';
import '../theme/app_theme.dart';
import '../widgets/metric_tile.dart';
import '../widgets/soft_panel.dart';
import 'practice_setup_page.dart';

/// Dashboard page with progress metrics and primary study actions.
class HomePage extends StatefulWidget {
  const HomePage({super.key, required this.onOpenTab});

  final ValueChanged<int> onOpenTab;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late Future<StudySummary> _summaryFuture;

  @override
  void initState() {
    super.initState();
    _summaryFuture = QuestionRepository.instance.getStudySummary();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return RefreshIndicator(
      onRefresh: () async => setState(
          () => _summaryFuture = QuestionRepository.instance.getStudySummary()),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(ZhishiSpacing.lg, ZhishiSpacing.md,
            ZhishiSpacing.lg, ZhishiSpacing.xl),
        children: [
          SoftPanel(
            padding: const EdgeInsets.all(ZhishiSpacing.lg),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('知拾',
                          style: theme.textTheme.headlineMedium
                              ?.copyWith(fontWeight: FontWeight.w900)),
                      const SizedBox(height: ZhishiSpacing.xxs),
                      Text('今天也稳稳向前一点点',
                          style: theme.textTheme.bodyMedium
                              ?.copyWith(color: ZhishiColors.auxiliary)),
                    ],
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: () => widget.onOpenTab(4),
                  icon: const Icon(Icons.tune, size: 18),
                  label: const Text('设置'),
                ),
              ],
            ),
          ),
          const SizedBox(height: ZhishiSpacing.lg),
          FutureBuilder<StudySummary>(
            future: _summaryFuture,
            builder: (context, snapshot) {
              final summary = snapshot.data;
              return GridView.count(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                childAspectRatio: 1.24,
                children: [
                  MetricTile(
                    icon: Icons.today_outlined,
                    label: '今日题数',
                    value: '${summary?.today.questionCount ?? 0}',
                    color: theme.colorScheme.primary,
                  ),
                  MetricTile(
                    icon: Icons.verified_outlined,
                    label: '今日正确率',
                    value:
                        '${(((summary?.today.correctRate ?? 0) * 100).round())}%',
                    color: AppTheme.success,
                  ),
                  MetricTile(
                    icon: Icons.timeline_outlined,
                    label: '累计刷题',
                    value: '${summary?.totalQuestionCount ?? 0}',
                    color: AppTheme.sky,
                  ),
                  MetricTile(
                    icon: Icons.timer_outlined,
                    label: '累计时长',
                    value: _formatMinutes(summary?.totalDurationSeconds ?? 0),
                    color: AppTheme.mint,
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: ZhishiSpacing.lg),
          SoftPanel(
            padding: const EdgeInsets.all(ZhishiSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('快捷入口', style: theme.textTheme.titleLarge),
                const SizedBox(height: ZhishiSpacing.md),
                _ActionButton(
                  icon: Icons.play_arrow_rounded,
                  title: '开始刷题',
                  color: theme.colorScheme.primary,
                  onTap: () => _openPractice(context, PracticeMode.sequential),
                ),
                const SizedBox(height: ZhishiSpacing.sm),
                Row(
                  children: [
                    Expanded(
                      child: _SmallActionButton(
                        icon: Icons.shuffle,
                        title: '随机练习',
                        onTap: () =>
                            _openPractice(context, PracticeMode.random),
                      ),
                    ),
                    const SizedBox(width: ZhishiSpacing.sm),
                    Expanded(
                      child: _SmallActionButton(
                        icon: Icons.bookmark,
                        title: '错题本',
                        onTap: () => widget.onOpenTab(2),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: ZhishiSpacing.sm),
                Row(
                  children: [
                    Expanded(
                      child: _SmallActionButton(
                        icon: Icons.assignment_outlined,
                        title: '模拟考试',
                        onTap: () => _openPractice(context, PracticeMode.exam),
                      ),
                    ),
                    const SizedBox(width: ZhishiSpacing.sm),
                    Expanded(
                      child: _SmallActionButton(
                        icon: Icons.bar_chart,
                        title: '学习统计',
                        onTap: () => widget.onOpenTab(3),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: ZhishiSpacing.lg),
          SoftPanel(
            onTap: () => widget.onOpenTab(1),
            padding: const EdgeInsets.all(ZhishiSpacing.lg),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                      color:
                          theme.colorScheme.secondary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(ZhishiRadii.button)),
                  child: Icon(Icons.upload_file,
                      color: theme.colorScheme.secondary),
                ),
                const SizedBox(width: ZhishiSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('导入题库',
                          style: theme.textTheme.titleSmall
                              ?.copyWith(fontWeight: FontWeight.w800)),
                      const SizedBox(height: ZhishiSpacing.xxs),
                      Text('Excel、TXT、DOCX 都从题库页进入',
                          style: theme.textTheme.bodySmall
                              ?.copyWith(color: ZhishiColors.auxiliary)),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openPractice(BuildContext context, PracticeMode mode) async {
    await Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => PracticeSetupPage(initialMode: mode)));
    if (mounted) {
      setState(
          () => _summaryFuture = QuestionRepository.instance.getStudySummary());
    }
  }
}

/// Prominent full-width action for the recommended study flow.
class _ActionButton extends StatelessWidget {
  const _ActionButton(
      {required this.icon,
      required this.title,
      required this.color,
      required this.onTap});

  final IconData icon;
  final String title;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      onPressed: onTap,
      icon: Icon(icon),
      label: Text(title),
      style: FilledButton.styleFrom(
          backgroundColor: color, minimumSize: const Size.fromHeight(56)),
    );
  }
}

/// Secondary quick action displayed in the dashboard grid.
class _SmallActionButton extends StatelessWidget {
  const _SmallActionButton(
      {required this.icon, required this.title, required this.onTap});

  final IconData icon;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
        onPressed: onTap, icon: Icon(icon, size: 18), label: Text(title));
  }
}

String _formatMinutes(int seconds) {
  final minutes = (seconds / 60).round();
  if (minutes < 60) return '${minutes}m';
  final hours = minutes ~/ 60;
  final rest = minutes % 60;
  return rest == 0 ? '${hours}h' : '${hours}h ${rest}m';
}
