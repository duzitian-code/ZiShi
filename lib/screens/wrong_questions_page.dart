import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../config/colors.dart';
import '../models/practice_mode.dart';
import '../models/wrong_question.dart';
import '../repositories/question_repository.dart';
import '../services/question_file_service.dart';
import '../theme/app_theme.dart';
import '../widgets/empty_state.dart';
import '../widgets/soft_panel.dart';
import 'practice_setup_page.dart';

/// Wrong-question notebook for review, mastery state, and export actions.
class WrongQuestionsPage extends StatefulWidget {
  const WrongQuestionsPage({super.key});

  @override
  State<WrongQuestionsPage> createState() => _WrongQuestionsPageState();
}

class _WrongQuestionsPageState extends State<WrongQuestionsPage> {
  WrongStatus? _status;
  late Future<List<WrongQuestionDetail>> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('错题本')),
      body: FutureBuilder<List<WrongQuestionDetail>>(
        future: _future,
        builder: (context, snapshot) {
          final details = snapshot.data ?? const [];
          return RefreshIndicator(
            onRefresh: () async => _reload(),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                  ZhishiSpacing.lg, ZhishiSpacing.xs, ZhishiSpacing.lg, 96),
              children: [
                _WrongActions(
                  onRetry: () => Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => const PracticeSetupPage(
                          initialMode: PracticeMode.wrong))),
                  onExport: _export,
                  onMarkMastered: () => _handleBatchAction('master_all'),
                  onMarkNotMastered: () => _handleBatchAction('not_mastered'),
                ),
                const SizedBox(height: ZhishiSpacing.md),
                SoftPanel(
                  padding: const EdgeInsets.all(ZhishiSpacing.md),
                  child: Wrap(
                    spacing: ZhishiSpacing.xs,
                    runSpacing: ZhishiSpacing.xs,
                    children: [
                      ChoiceChip(
                          label: const Text('全部'),
                          selected: _status == null,
                          onSelected: (_) => _setStatus(null)),
                      ChoiceChip(
                          label: const Text('未掌握'),
                          selected: _status == WrongStatus.notMastered,
                          onSelected: (_) =>
                              _setStatus(WrongStatus.notMastered)),
                      ChoiceChip(
                          label: const Text('已掌握'),
                          selected: _status == WrongStatus.mastered,
                          onSelected: (_) => _setStatus(WrongStatus.mastered)),
                    ],
                  ),
                ),
                const SizedBox(height: ZhishiSpacing.md),
                if (snapshot.connectionState == ConnectionState.waiting)
                  const Center(
                      child: Padding(
                          padding: EdgeInsets.all(ZhishiSpacing.xxl),
                          child: CircularProgressIndicator()))
                else if (details.isEmpty)
                  EmptyState(
                    icon: Icons.bookmark_border,
                    title: '错题本很清爽',
                    message: '答错的题会自动收进这里，方便之后复盘。',
                    action: FilledButton.icon(
                      onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(
                              builder: (_) => const PracticeSetupPage(
                                  initialMode: PracticeMode.sequential))),
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: const Text('去练习'),
                    ),
                  )
                else
                  ...details.map((detail) => Padding(
                        padding:
                            const EdgeInsets.only(bottom: ZhishiSpacing.sm),
                        child: _WrongTile(
                          detail: detail,
                          onToggle: () => _toggle(detail),
                          onDelete: () => _delete(detail),
                        ),
                      )),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<List<WrongQuestionDetail>> _load() =>
      QuestionRepository.instance.getWrongQuestions(status: _status);

  void _reload() => setState(() => _future = _load());

  void _setStatus(WrongStatus? status) {
    setState(() {
      _status = status;
      _future = _load();
    });
  }

  Future<void> _toggle(WrongQuestionDetail detail) async {
    try {
      final next = detail.entry.status == WrongStatus.mastered
          ? WrongStatus.notMastered
          : WrongStatus.mastered;
      await QuestionRepository.instance
          .updateWrongStatus(detail.question.id!, next);
      if (mounted) _reload();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('更新失败：$error')));
    }
  }

  Future<void> _delete(WrongQuestionDetail detail) async {
    try {
      await QuestionRepository.instance
          .deleteWrongQuestion(detail.question.id!);
      if (mounted) _reload();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('删除失败：$error')));
    }
  }

  Future<void> _export() async {
    try {
      final details = await QuestionRepository.instance.getWrongQuestions();
      if (details.isEmpty) {
        if (!mounted) return;
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('当前没有可导出的错题')));
        return;
      }
      final path =
          await QuestionFileService.instance.exportWrongQuestions(details);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('已导出到 $path')));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('$error')));
    }
  }

  Future<void> _handleBatchAction(String value) async {
    try {
      final details =
          await QuestionRepository.instance.getWrongQuestions(status: _status);
      final status = value == 'master_all'
          ? WrongStatus.mastered
          : WrongStatus.notMastered;
      for (final detail in details) {
        await QuestionRepository.instance
            .updateWrongStatus(detail.question.id!, status);
      }
      if (mounted) _reload();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('批量操作失败：$error')));
    }
  }
}

/// Top action cluster for wrong-question review workflows.
class _WrongActions extends StatelessWidget {
  const _WrongActions(
      {required this.onRetry,
      required this.onExport,
      required this.onMarkMastered,
      required this.onMarkNotMastered});

  final VoidCallback onRetry;
  final VoidCallback onExport;
  final VoidCallback onMarkMastered;
  final VoidCallback onMarkNotMastered;

  @override
  Widget build(BuildContext context) {
    return SoftPanel(
      padding: const EdgeInsets.all(ZhishiSpacing.md),
      child: Wrap(
        spacing: ZhishiSpacing.xs,
        runSpacing: ZhishiSpacing.xs,
        children: [
          FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.replay),
              label: const Text('错题重练')),
          ElevatedButton.icon(
              onPressed: onExport,
              icon: const Icon(Icons.download),
              label: const Text('导出')),
          ElevatedButton.icon(
              onPressed: onMarkMastered,
              icon: const Icon(Icons.done_all),
              label: const Text('全标掌握')),
          ElevatedButton.icon(
              onPressed: onMarkNotMastered,
              icon: const Icon(Icons.refresh),
              label: const Text('全标未掌握')),
        ],
      ),
    );
  }
}

/// Review card for one wrong question and its mastery controls.
class _WrongTile extends StatelessWidget {
  const _WrongTile(
      {required this.detail, required this.onToggle, required this.onDelete});

  final WrongQuestionDetail detail;
  final VoidCallback onToggle;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final question = detail.question;
    final entry = detail.entry;
    final mastered = entry.status == WrongStatus.mastered;
    return SoftPanel(
      padding: const EdgeInsets.all(ZhishiSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
              question.plainStem.isEmpty
                  ? question.content
                  : question.plainStem,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context)
                  .textTheme
                  .titleSmall
                  ?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: ZhishiSpacing.xs),
          Text('正确答案：${question.answer}',
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(fontWeight: FontWeight.w700)),
          if (question.analysis.isNotEmpty) ...[
            const SizedBox(height: ZhishiSpacing.xs),
            Text(question.analysis,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(color: ZhishiColors.auxiliary)),
          ],
          const SizedBox(height: ZhishiSpacing.sm),
          Wrap(
            spacing: ZhishiSpacing.xs,
            runSpacing: ZhishiSpacing.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _Chip(
                  icon: Icons.error_outline,
                  text: '${entry.wrongCount} 次错误',
                  color: AppTheme.error),
              _Chip(
                  icon: Icons.event_repeat,
                  text: _reviewText(entry.reviewAt),
                  color: AppTheme.sky),
              FilterChip(
                selected: mastered,
                label: Text(mastered ? '已掌握' : '未掌握'),
                avatar: Icon(
                    mastered
                        ? Icons.check_circle
                        : Icons.radio_button_unchecked,
                    size: 18),
                onSelected: (_) => onToggle(),
              ),
              ElevatedButton.icon(
                onPressed: onDelete,
                icon: const Icon(Icons.close, size: 18),
                label: const Text('移出'),
                style: ElevatedButton.styleFrom(
                    foregroundColor: ZhishiColors.error),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Compact review metadata pill.
class _Chip extends StatelessWidget {
  const _Chip({required this.icon, required this.text, required this.color});

  final IconData icon;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
          horizontal: ZhishiSpacing.xs, vertical: ZhishiSpacing.xxs),
      decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(ZhishiRadii.button)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: ZhishiSpacing.xxs),
        Text(text,
            style: Theme.of(context)
                .textTheme
                .labelSmall
                ?.copyWith(color: color, fontWeight: FontWeight.w700))
      ]),
    );
  }
}

String _reviewText(int timestamp) {
  if (timestamp <= 0) return '待复习';
  return DateFormat('MM-dd')
      .format(DateTime.fromMillisecondsSinceEpoch(timestamp));
}
