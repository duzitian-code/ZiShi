import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../config/colors.dart';
import '../models/study_stats.dart';
import '../repositories/question_repository.dart';
import '../theme/app_theme.dart';
import '../widgets/metric_tile.dart';
import '../widgets/soft_panel.dart';

/// Learning analytics page with progress metrics and review distributions.
class StatsPage extends StatefulWidget {
  const StatsPage({super.key});

  @override
  State<StatsPage> createState() => _StatsPageState();
}

class _StatsPageState extends State<StatsPage> {
  late Future<StudySummary> _future;

  @override
  void initState() {
    super.initState();
    _future = QuestionRepository.instance.getStudySummary();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('学习统计')),
      body: FutureBuilder<StudySummary>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final summary = snapshot.data ??
              const StudySummary(
                today: DailyStat(
                    date: '',
                    questionCount: 0,
                    correctCount: 0,
                    durationSeconds: 0),
                totalQuestionCount: 0,
                totalCorrectCount: 0,
                totalDurationSeconds: 0,
                dailyStats: [],
                wrongByDifficulty: [],
                wrongByChapter: [],
              );
          return RefreshIndicator(
            onRefresh: () async => setState(
                () => _future = QuestionRepository.instance.getStudySummary()),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(ZhishiSpacing.lg,
                  ZhishiSpacing.xs, ZhishiSpacing.lg, ZhishiSpacing.xl),
              children: [
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 1.24,
                  children: [
                    MetricTile(
                        icon: Icons.today_outlined,
                        label: '今日题数',
                        value: '${summary.today.questionCount}',
                        color: Theme.of(context).colorScheme.primary),
                    MetricTile(
                        icon: Icons.verified_outlined,
                        label: '今日正确率',
                        value: '${(summary.today.correctRate * 100).round()}%',
                        color: AppTheme.success),
                    MetricTile(
                        icon: Icons.all_inclusive,
                        label: '累计题数',
                        value: '${summary.totalQuestionCount}',
                        color: AppTheme.sky),
                    MetricTile(
                        icon: Icons.timer_outlined,
                        label: '累计时长',
                        value: _formatDuration(summary.totalDurationSeconds),
                        color: AppTheme.mint),
                  ],
                ),
                const SizedBox(height: ZhishiSpacing.md),
                SoftPanel(
                    padding: const EdgeInsets.all(ZhishiSpacing.lg),
                    child: _TrendChart(stats: summary.dailyStats)),
                const SizedBox(height: ZhishiSpacing.md),
                SoftPanel(
                    padding: const EdgeInsets.all(ZhishiSpacing.lg),
                    child: _WrongDifficultyChart(
                        items: summary.wrongByDifficulty)),
                const SizedBox(height: ZhishiSpacing.md),
                SoftPanel(
                    padding: const EdgeInsets.all(ZhishiSpacing.lg),
                    child: _ChapterList(items: summary.wrongByChapter)),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Bar chart showing daily question volume.
class _TrendChart extends StatelessWidget {
  const _TrendChart({required this.stats});

  final List<DailyStat> stats;

  @override
  Widget build(BuildContext context) {
    final maxY = stats
        .fold<int>(1,
            (max, item) => item.questionCount > max ? item.questionCount : max)
        .toDouble();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('学习趋势',
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: ZhishiSpacing.md),
        SizedBox(
          height: 190,
          child: stats.isEmpty
              ? Center(
                  child: Text('暂无练习记录',
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.copyWith(color: ZhishiColors.auxiliary)))
              : BarChart(
                  BarChartData(
                    maxY: maxY + 2,
                    gridData: const FlGridData(show: false),
                    borderData: FlBorderData(show: false),
                    titlesData: FlTitlesData(
                      leftTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false)),
                      topTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false)),
                      rightTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false)),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          getTitlesWidget: (value, meta) {
                            final index = value.toInt();
                            if (index < 0 || index >= stats.length) {
                              return const SizedBox.shrink();
                            }
                            return Padding(
                                padding: const EdgeInsets.only(
                                    top: ZhishiSpacing.xs),
                                child: Text(stats[index].date.substring(5),
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelSmall));
                          },
                        ),
                      ),
                    ),
                    barGroups: stats.asMap().entries.map((entry) {
                      return BarChartGroupData(x: entry.key, barRods: [
                        BarChartRodData(
                            toY: entry.value.questionCount.toDouble(),
                            width: 16,
                            borderRadius:
                                BorderRadius.circular(ZhishiRadii.button),
                            color: Theme.of(context).colorScheme.primary),
                      ]);
                    }).toList(),
                  ),
                ),
        ),
      ],
    );
  }
}

/// Pie chart for wrong-question difficulty distribution.
class _WrongDifficultyChart extends StatelessWidget {
  const _WrongDifficultyChart({required this.items});

  final List<DistributionItem> items;

  @override
  Widget build(BuildContext context) {
    final colors = [
      AppTheme.success,
      const Color(0xFFFF9800),
      AppTheme.error,
      AppTheme.sky
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('错题难度分布',
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: ZhishiSpacing.md),
        SizedBox(
          height: 190,
          child: items.isEmpty
              ? Center(
                  child: Text('暂无错题',
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.copyWith(color: ZhishiColors.auxiliary)))
              : PieChart(
                  PieChartData(
                    sectionsSpace: 4,
                    centerSpaceRadius: 36,
                    sections: items.asMap().entries.map((entry) {
                      return PieChartSectionData(
                        value: entry.value.count.toDouble(),
                        title: '${entry.value.label}\n${entry.value.count}',
                        radius: 56,
                        color: colors[entry.key % colors.length],
                        titleStyle: Theme.of(context)
                            .textTheme
                            .labelMedium
                            ?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w800),
                      );
                    }).toList(),
                  ),
                ),
        ),
      ],
    );
  }
}

/// Ranked list of chapters with wrong-question counts.
class _ChapterList extends StatelessWidget {
  const _ChapterList({required this.items});

  final List<DistributionItem> items;

  @override
  Widget build(BuildContext context) {
    final max =
        items.fold<int>(1, (max, item) => item.count > max ? item.count : max);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('错题章节分布',
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: ZhishiSpacing.sm),
        if (items.isEmpty)
          Center(
              child: Padding(
                  padding: const EdgeInsets.all(ZhishiSpacing.xl),
                  child: Text('暂无章节错题',
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.copyWith(color: ZhishiColors.auxiliary))))
        else
          ...items.map((item) => Padding(
                padding: const EdgeInsets.only(bottom: ZhishiSpacing.sm),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Expanded(child: Text(item.label)),
                      Text('${item.count}')
                    ]),
                    const SizedBox(height: ZhishiSpacing.xs),
                    ClipRRect(
                        borderRadius: BorderRadius.circular(ZhishiRadii.pill),
                        child: LinearProgressIndicator(
                            value: item.count / max, minHeight: 8)),
                  ],
                ),
              )),
      ],
    );
  }
}

String _formatDuration(int seconds) {
  final minutes = (seconds / 60).round();
  if (minutes < 60) return '${minutes}m';
  return '${minutes ~/ 60}h ${minutes % 60}m';
}
