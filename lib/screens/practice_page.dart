import 'dart:async';

import 'package:flutter/material.dart';

import '../config/colors.dart';
import '../models/practice_mode.dart';
import '../models/question.dart';
import '../repositories/question_repository.dart';
import '../theme/app_theme.dart';
import '../widgets/answer_button.dart';
import '../widgets/empty_state.dart';
import '../widgets/progress_bar.dart';
import '../widgets/question_card.dart';
import '../widgets/soft_panel.dart';

/// Interactive practice page that records answers and shows feedback.
class PracticePage extends StatefulWidget {
  const PracticePage(
      {super.key,
      required this.mode,
      required this.questionCount,
      required this.secondsPerQuestion});

  final PracticeMode mode;
  final int questionCount;
  final int secondsPerQuestion;

  @override
  State<PracticePage> createState() => _PracticePageState();
}

class _PracticePageState extends State<PracticePage> {
  late Future<List<Question>> _future;
  final _describeController = TextEditingController();
  final _selected = <String>{};
  final _results = <_AnswerResult>[];
  List<Question> _loadedQuestions = const [];
  Timer? _timer;
  var _index = 0;
  var _remainingSeconds = 0;
  var _answered = false;
  var _lastCorrect = false;
  var _saving = false;

  @override
  void initState() {
    super.initState();
    _future = QuestionRepository.instance
        .getPracticeQuestions(widget.mode, widget.questionCount);
    _remainingSeconds = widget.secondsPerQuestion;
  }

  @override
  void dispose() {
    _timer?.cancel();
    _describeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.mode.label)),
      body: FutureBuilder<List<Question>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final questions = snapshot.data ?? const [];
          _loadedQuestions = questions;
          if (questions.isEmpty) {
            return EmptyState(
              icon: widget.mode == PracticeMode.wrong
                  ? Icons.bookmark_border
                  : Icons.library_books_outlined,
              title: widget.mode == PracticeMode.wrong ? '暂无未掌握错题' : '暂无可练习题目',
              message: widget.mode == PracticeMode.wrong
                  ? '答错题目会自动进入这里，标记掌握后就不会出现在重练中。'
                  : '请先在题库页导入或添加题目。',
              action: FilledButton.icon(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.arrow_back),
                  label: const Text('返回')),
            );
          }
          _startTimerIfNeeded();
          if (_index >= questions.length) {
            return _ResultView(
                results: _results,
                total: questions.length,
                onDone: () => Navigator.pop(context));
          }

          final question = questions[_index];
          return ListView(
            padding: const EdgeInsets.fromLTRB(ZhishiSpacing.lg,
                ZhishiSpacing.sm, ZhishiSpacing.lg, ZhishiSpacing.xl),
            children: [
              ProgressBar(
                  value: (_index + (_answered ? 1 : 0)) / questions.length,
                  label: '${widget.mode.shortLabel}进度'),
              const SizedBox(height: ZhishiSpacing.sm),
              Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: ZhishiSpacing.sm, vertical: ZhishiSpacing.xs),
                  decoration: BoxDecoration(
                      color: Theme.of(context)
                          .colorScheme
                          .primary
                          .withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(ZhishiRadii.button)),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.timer_outlined,
                          size: 18,
                          color: Theme.of(context).colorScheme.primary),
                      const SizedBox(width: ZhishiSpacing.xs),
                      Text('剩余 $_remainingSeconds 秒',
                          style: Theme.of(context)
                              .textTheme
                              .labelLarge
                              ?.copyWith(
                                  color: Theme.of(context).colorScheme.primary,
                                  fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: ZhishiSpacing.sm),
              QuestionCard(
                  question: question,
                  index: _index + 1,
                  total: questions.length),
              const SizedBox(height: ZhishiSpacing.md),
              ..._answerWidgets(question),
              const SizedBox(height: ZhishiSpacing.md),
              FilledButton.icon(
                onPressed:
                    _saving || (_answered && widget.mode != PracticeMode.exam)
                        ? null
                        : () => _submit(question, questions.length),
                icon: _saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.check),
                label:
                    Text(widget.mode == PracticeMode.exam ? '确认并下一题' : '确认答案'),
              ),
              if (_answered && widget.mode != PracticeMode.exam) ...[
                const SizedBox(height: ZhishiSpacing.md),
                _AnalysisPanel(question: question, correct: _lastCorrect),
                const SizedBox(height: ZhishiSpacing.sm),
                FilledButton.icon(
                    onPressed: () => _next(questions.length),
                    icon: const Icon(Icons.arrow_forward),
                    label:
                        Text(_index == questions.length - 1 ? '查看结果' : '下一题')),
              ],
            ],
          );
        },
      ),
    );
  }

  List<Widget> _answerWidgets(Question question) {
    if (question.type == QuestionType.describe) {
      return [
        TextField(
          controller: _describeController,
          minLines: 4,
          maxLines: 8,
          enabled: !_answered || widget.mode == PracticeMode.exam,
          decoration: const InputDecoration(
              labelText: '输入答案', alignLabelWithHint: true),
        ),
      ];
    }
    return question.options.map((option) {
      final correctKeys = question.answer
          .toUpperCase()
          .replaceAll(RegExp(r'[^A-H]'), '')
          .split('');
      final correct = _answered && widget.mode != PracticeMode.exam
          ? (question.type == QuestionType.multiple
                  ? correctKeys.contains(option.key)
                  : question.evaluate(option.key))
              ? true
              : _selected.contains(option.key)
                  ? false
                  : null
          : null;
      return Padding(
        padding: const EdgeInsets.only(bottom: ZhishiSpacing.sm),
        child: AnswerButton(
          label: option.key,
          text: option.text,
          selected: _selected.contains(option.key),
          correct: correct,
          onTap: _answered && widget.mode != PracticeMode.exam
              ? () {}
              : () => _toggleOption(question, option.key),
        ),
      );
    }).toList();
  }

  void _toggleOption(Question question, String key) {
    setState(() {
      if (question.type == QuestionType.multiple) {
        _selected.contains(key) ? _selected.remove(key) : _selected.add(key);
      } else {
        _selected
          ..clear()
          ..add(key);
      }
    });
  }

  void _startTimerIfNeeded() {
    _timer ??= Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _answered) return;
      if (_remainingSeconds <= 1) {
        setState(() => _remainingSeconds = 0);
        if (_loadedQuestions.isNotEmpty &&
            _index < _loadedQuestions.length &&
            !_saving) {
          _submit(_loadedQuestions[_index], _loadedQuestions.length,
              allowBlank: true);
        }
      } else {
        setState(() => _remainingSeconds--);
      }
    });
  }

  Future<void> _submit(Question question, int total,
      {bool allowBlank = false}) async {
    final selectedAnswer = question.type == QuestionType.describe
        ? _describeController.text.trim()
        : (_selected.toList()..sort()).join();
    if (selectedAnswer.isEmpty && !allowBlank) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('请先选择或填写答案')));
      return;
    }
    setState(() => _saving = true);
    final elapsed = widget.secondsPerQuestion - _remainingSeconds;
    final correct = question.evaluate(selectedAnswer);
    try {
      await QuestionRepository.instance.recordAnswer(
        question: question,
        selectedAnswer: selectedAnswer,
        isCorrect: correct,
        durationSeconds: elapsed <= 0 ? widget.secondsPerQuestion : elapsed,
        mode: widget.mode,
      );
      _results.add(_AnswerResult(
          question: question,
          selectedAnswer: selectedAnswer,
          correct: correct));
      if (!mounted) return;
      setState(() {
        _saving = false;
        _answered = true;
        _lastCorrect = correct;
      });
      if (widget.mode == PracticeMode.exam) {
        _next(total);
      }
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('保存答题记录失败：$error')));
    }
  }

  void _next(int total) {
    setState(() {
      _index++;
      _selected.clear();
      _describeController.clear();
      _answered = false;
      _remainingSeconds = widget.secondsPerQuestion;
      if (_index >= total) _timer?.cancel();
    });
  }
}

/// Feedback card shown after an answer is submitted.
class _AnalysisPanel extends StatelessWidget {
  const _AnalysisPanel({required this.question, required this.correct});

  final Question question;
  final bool correct;

  @override
  Widget build(BuildContext context) {
    final color = correct ? AppTheme.success : AppTheme.error;
    return SoftPanel(
      padding: const EdgeInsets.all(ZhishiSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(correct ? Icons.check_circle : Icons.cancel, color: color),
              const SizedBox(width: ZhishiSpacing.xs),
              Text(correct ? '回答正确' : '回答错误',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(color: color, fontWeight: FontWeight.w800)),
            ],
          ),
          const SizedBox(height: ZhishiSpacing.sm),
          Text('正确答案：${question.answer}',
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(fontWeight: FontWeight.w700)),
          if (question.analysis.trim().isNotEmpty) ...[
            const SizedBox(height: ZhishiSpacing.xs),
            Text(question.analysis,
                style: Theme.of(context).textTheme.bodyMedium),
          ],
        ],
      ),
    );
  }
}

/// Final summary page after a practice or exam session.
class _ResultView extends StatelessWidget {
  const _ResultView(
      {required this.results, required this.total, required this.onDone});

  final List<_AnswerResult> results;
  final int total;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final correct = results.where((result) => result.correct).length;
    final rate = total == 0 ? 0 : (correct / total * 100).round();
    return ListView(
      padding: const EdgeInsets.fromLTRB(ZhishiSpacing.lg, ZhishiSpacing.md,
          ZhishiSpacing.lg, ZhishiSpacing.xl),
      children: [
        SoftPanel(
          padding: const EdgeInsets.all(ZhishiSpacing.xl),
          child: Column(
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                    color: Theme.of(context)
                        .colorScheme
                        .primary
                        .withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(ZhishiRadii.card)),
                child: Icon(Icons.emoji_events_outlined,
                    size: 40, color: Theme.of(context).colorScheme.primary),
              ),
              const SizedBox(height: ZhishiSpacing.sm),
              Text('完成啦',
                  style: Theme.of(context)
                      .textTheme
                      .headlineSmall
                      ?.copyWith(fontWeight: FontWeight.w900)),
              const SizedBox(height: ZhishiSpacing.xs),
              Text('答对 $correct / $total 题，正确率 $rate%',
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: ZhishiSpacing.lg),
              FilledButton.icon(
                  onPressed: onDone,
                  icon: const Icon(Icons.done),
                  label: const Text('回到首页')),
            ],
          ),
        ),
        const SizedBox(height: ZhishiSpacing.md),
        ...results.asMap().entries.map((entry) {
          final result = entry.value;
          return Padding(
            padding: const EdgeInsets.only(bottom: ZhishiSpacing.sm),
            child: SoftPanel(
              padding: const EdgeInsets.all(ZhishiSpacing.md),
              child: Row(
                children: [
                  Icon(result.correct ? Icons.check_circle : Icons.cancel,
                      color:
                          result.correct ? AppTheme.success : AppTheme.error),
                  const SizedBox(width: ZhishiSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('第 ${entry.key + 1} 题',
                            style: Theme.of(context)
                                .textTheme
                                .labelLarge
                                ?.copyWith(fontWeight: FontWeight.w800)),
                        const SizedBox(height: ZhishiSpacing.xxs),
                        Text(
                            '你的答案：${result.selectedAnswer.isEmpty ? '未作答' : result.selectedAnswer} · 正确答案：${result.question.answer}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }
}

/// Lightweight answer result used by the final summary.
class _AnswerResult {
  const _AnswerResult(
      {required this.question,
      required this.selectedAnswer,
      required this.correct});

  final Question question;
  final String selectedAnswer;
  final bool correct;
}
