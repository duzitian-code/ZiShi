import 'package:flutter/material.dart';

import '../config/colors.dart';
import '../models/question.dart';
import '../repositories/question_repository.dart';
import '../services/question_file_service.dart';
import '../widgets/empty_state.dart';
import '../widgets/soft_panel.dart';
import 'question_editor_page.dart';

/// Question library page for search, filtering, import, export, and editing.
class QuestionBankPage extends StatefulWidget {
  const QuestionBankPage({super.key});

  @override
  State<QuestionBankPage> createState() => _QuestionBankPageState();
}

class _QuestionBankPageState extends State<QuestionBankPage> {
  static const _pageSize = 50;

  final _searchController = TextEditingController();
  Difficulty? _difficulty;
  String? _tag;
  String? _chapter;
  var _visibleLimit = _pageSize;
  late Future<_BankData> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('题库')),
      body: FutureBuilder<_BankData>(
        future: _future,
        builder: (context, snapshot) {
          final data = snapshot.data;
          return RefreshIndicator(
            onRefresh: () async => _reload(),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                  ZhishiSpacing.lg, ZhishiSpacing.xs, ZhishiSpacing.lg, 96),
              children: [
                _BankActions(
                    onImport: _importQuestions,
                    onExport: _exportQuestions,
                    onAdd: _openEditor),
                const SizedBox(height: ZhishiSpacing.md),
                _FilterPanel(
                  searchController: _searchController,
                  difficulty: _difficulty,
                  tag: _tag,
                  chapter: _chapter,
                  tags: data?.tags ?? const [],
                  chapters: data?.chapters ?? const [],
                  onChanged: (difficulty, tag, chapter) {
                    setState(() {
                      _difficulty = difficulty;
                      _tag = tag;
                      _chapter = chapter;
                      _visibleLimit = _pageSize;
                      _future = _load();
                    });
                  },
                  onSearch: () {
                    _visibleLimit = _pageSize;
                    _reload();
                  },
                ),
                const SizedBox(height: ZhishiSpacing.md),
                if (snapshot.connectionState == ConnectionState.waiting)
                  const Center(
                      child: Padding(
                          padding: EdgeInsets.all(ZhishiSpacing.xxl),
                          child: CircularProgressIndicator()))
                else if ((data?.questions ?? const []).isEmpty)
                  EmptyState(
                    icon: Icons.library_books_outlined,
                    title: '还没有匹配题目',
                    message: '可以导入题库，或手动添加一题开始整理。',
                    action: FilledButton.icon(
                        onPressed: _openEditor,
                        icon: const Icon(Icons.add),
                        label: const Text('添加题目')),
                  )
                else ...[
                  ...data!.questions.map((question) => Padding(
                        padding:
                            const EdgeInsets.only(bottom: ZhishiSpacing.sm),
                        child: _QuestionTile(
                          question: question,
                          onEdit: () => _openEditor(question),
                          onDelete: () => _deleteQuestion(question),
                        ),
                      )),
                  if (data.questions.length >= _visibleLimit)
                    ElevatedButton.icon(
                      onPressed: () {
                        setState(() {
                          _visibleLimit += _pageSize;
                          _future = _load();
                        });
                      },
                      icon: const Icon(Icons.expand_more),
                      label: const Text('加载更多'),
                    ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  Future<_BankData> _load() async {
    final repository = QuestionRepository.instance;
    final questions = await repository.getQuestions(
      query: _searchController.text,
      difficulty: _difficulty,
      tag: _tag,
      chapter: _chapter,
      limit: _visibleLimit,
    );
    return _BankData(
      questions: questions,
      tags: await repository.getTags(),
      chapters: await repository.getChapters(),
    );
  }

  void _reload() {
    setState(() => _future = _load());
  }

  Future<void> _openEditor([Question? question]) async {
    final changed = await Navigator.of(context).push<bool>(MaterialPageRoute(
        builder: (_) => QuestionEditorPage(question: question)));
    if (changed == true && mounted) _reload();
  }

  Future<void> _importQuestions() async {
    try {
      final result = await QuestionFileService.instance.pickAndParseQuestions();
      if (result == null) return;
      await QuestionRepository.instance.insertQuestions(result.questions);
      if (!mounted) return;
      _reload();
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content:
              Text('已从 ${result.sourceName} 导入 ${result.questions.length} 题')));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('$error')));
    }
  }

  Future<void> _exportQuestions() async {
    try {
      final questions = await QuestionRepository.instance.getQuestions();
      if (questions.isEmpty) {
        if (!mounted) return;
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('当前没有可导出的题目')));
        return;
      }
      final path =
          await QuestionFileService.instance.exportQuestions(questions);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('已导出到 $path')));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('$error')));
    }
  }

  Future<void> _deleteQuestion(Question question) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('删除题目'),
        content: const Text('这道题和相关错题记录会一起删除。'),
        actions: [
          ElevatedButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('取消')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('删除')),
        ],
      ),
    );
    if (confirmed != true || question.id == null) return;
    await QuestionRepository.instance.deleteQuestion(question.id!);
    if (mounted) _reload();
  }
}

/// Primary question-bank commands displayed as full Material buttons.
class _BankActions extends StatelessWidget {
  const _BankActions(
      {required this.onImport, required this.onExport, required this.onAdd});

  final VoidCallback onImport;
  final VoidCallback onExport;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return SoftPanel(
      padding: const EdgeInsets.all(ZhishiSpacing.md),
      child: Wrap(
        spacing: ZhishiSpacing.xs,
        runSpacing: ZhishiSpacing.xs,
        children: [
          FilledButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add),
              label: const Text('添加题目')),
          ElevatedButton.icon(
              onPressed: onImport,
              icon: const Icon(Icons.upload_file),
              label: const Text('导入')),
          ElevatedButton.icon(
              onPressed: onExport,
              icon: const Icon(Icons.download),
              label: const Text('导出')),
        ],
      ),
    );
  }
}

/// Search and taxonomy filters for narrowing the question list.
class _FilterPanel extends StatelessWidget {
  const _FilterPanel({
    required this.searchController,
    required this.difficulty,
    required this.tag,
    required this.chapter,
    required this.tags,
    required this.chapters,
    required this.onChanged,
    required this.onSearch,
  });

  final TextEditingController searchController;
  final Difficulty? difficulty;
  final String? tag;
  final String? chapter;
  final List<String> tags;
  final List<String> chapters;
  final void Function(Difficulty? difficulty, String? tag, String? chapter)
      onChanged;
  final VoidCallback onSearch;

  @override
  Widget build(BuildContext context) {
    return SoftPanel(
      padding: const EdgeInsets.all(ZhishiSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: searchController,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => onSearch(),
            decoration: const InputDecoration(
              hintText: '搜索题目、答案、解析',
              prefixIcon: Icon(Icons.search),
            ),
          ),
          const SizedBox(height: ZhishiSpacing.sm),
          FilledButton.icon(
              onPressed: onSearch,
              icon: const Icon(Icons.search),
              label: const Text('搜索')),
          const SizedBox(height: ZhishiSpacing.sm),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChoiceChip(
                  label: const Text('全部难度'),
                  selected: difficulty == null,
                  onSelected: (_) => onChanged(null, tag, chapter)),
              ...Difficulty.values.map((item) => ChoiceChip(
                    label: Text(item.label),
                    selected: difficulty == item,
                    onSelected: (_) => onChanged(item, tag, chapter),
                  )),
            ],
          ),
          if (tags.isNotEmpty) ...[
            const SizedBox(height: ZhishiSpacing.sm),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ChoiceChip(
                    label: const Text('全部标签'),
                    selected: tag == null,
                    onSelected: (_) => onChanged(difficulty, null, chapter)),
                ...tags.take(8).map((item) => ChoiceChip(
                      label: Text(item),
                      selected: tag == item,
                      onSelected: (_) => onChanged(difficulty, item, chapter),
                    )),
              ],
            ),
          ],
          if (chapters.isNotEmpty) ...[
            const SizedBox(height: ZhishiSpacing.sm),
            DropdownButtonFormField<String?>(
              initialValue: chapter,
              decoration: const InputDecoration(labelText: '章节'),
              items: [
                const DropdownMenuItem<String?>(
                    value: null, child: Text('全部章节')),
                ...chapters.map((item) =>
                    DropdownMenuItem<String?>(value: item, child: Text(item))),
              ],
              onChanged: (value) => onChanged(difficulty, tag, value),
            ),
          ],
        ],
      ),
    );
  }
}

/// Single question row with metadata and edit/delete commands.
class _QuestionTile extends StatelessWidget {
  const _QuestionTile(
      {required this.question, required this.onEdit, required this.onDelete});

  final Question question;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SoftPanel(
      padding: const EdgeInsets.all(ZhishiSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            question.plainStem.isEmpty ? question.content : question.plainStem,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleSmall
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: ZhishiSpacing.sm),
          Wrap(
            spacing: ZhishiSpacing.xs,
            runSpacing: ZhishiSpacing.xs,
            children: [
              _InfoChip(
                  label: question.type.label, color: theme.colorScheme.primary),
              _InfoChip(
                  label: question.difficulty.label,
                  color: _difficultyColor(question.difficulty)),
              if (question.chapter.isNotEmpty)
                _InfoChip(label: question.chapter, color: Colors.blueGrey),
              ...question.tags
                  .take(3)
                  .map((tag) => _InfoChip(label: tag, color: Colors.teal)),
            ],
          ),
          const SizedBox(height: ZhishiSpacing.sm),
          Wrap(
            spacing: ZhishiSpacing.xs,
            runSpacing: ZhishiSpacing.xs,
            children: [
              ElevatedButton.icon(
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit, size: 18),
                  label: const Text('编辑')),
              ElevatedButton.icon(
                onPressed: onDelete,
                icon: const Icon(Icons.delete_outline, size: 18),
                label: const Text('删除'),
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

/// Lightweight metadata pill for question type, difficulty, chapter, and tags.
class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
          horizontal: ZhishiSpacing.xs, vertical: ZhishiSpacing.xxs),
      decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(ZhishiRadii.button)),
      child: Text(label,
          style: Theme.of(context)
              .textTheme
              .labelSmall
              ?.copyWith(color: color, fontWeight: FontWeight.w700)),
    );
  }
}

/// Aggregated data required to render the question bank page.
class _BankData {
  const _BankData(
      {required this.questions, required this.tags, required this.chapters});

  final List<Question> questions;
  final List<String> tags;
  final List<String> chapters;
}

Color _difficultyColor(Difficulty difficulty) {
  return switch (difficulty) {
    Difficulty.easy => ZhishiColors.success,
    Difficulty.medium => ZhishiColors.warning,
    Difficulty.hard => ZhishiColors.error,
  };
}
