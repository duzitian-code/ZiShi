import 'package:flutter/material.dart';

import '../config/colors.dart';
import '../models/question.dart';
import '../repositories/question_repository.dart';
import '../widgets/soft_panel.dart';

/// Form page for creating or updating one question.
class QuestionEditorPage extends StatefulWidget {
  const QuestionEditorPage({super.key, this.question});

  final Question? question;

  @override
  State<QuestionEditorPage> createState() => _QuestionEditorPageState();
}

class _QuestionEditorPageState extends State<QuestionEditorPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _contentController;
  late final TextEditingController _answerController;
  late final TextEditingController _analysisController;
  late final TextEditingController _tagsController;
  late final TextEditingController _chapterController;
  late QuestionType _type;
  late Difficulty _difficulty;
  var _saving = false;

  @override
  void initState() {
    super.initState();
    final question = widget.question;
    _contentController = TextEditingController(text: question?.content ?? '');
    _answerController = TextEditingController(text: question?.answer ?? '');
    _analysisController = TextEditingController(text: question?.analysis ?? '');
    _tagsController =
        TextEditingController(text: question?.tags.join(',') ?? '');
    _chapterController = TextEditingController(text: question?.chapter ?? '');
    _type = question?.type ?? QuestionType.single;
    _difficulty = question?.difficulty ?? Difficulty.easy;
  }

  @override
  void dispose() {
    _contentController.dispose();
    _answerController.dispose();
    _analysisController.dispose();
    _tagsController.dispose();
    _chapterController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.question == null ? '添加题目' : '编辑题目')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(ZhishiSpacing.lg, ZhishiSpacing.sm,
              ZhishiSpacing.lg, ZhishiSpacing.xl),
          children: [
            SoftPanel(
              padding: const EdgeInsets.all(ZhishiSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('题目内容', style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: ZhishiSpacing.sm),
                  TextFormField(
                    controller: _contentController,
                    minLines: 5,
                    maxLines: 12,
                    decoration: const InputDecoration(
                        labelText: '题目内容', alignLabelWithHint: true),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? '请输入题目内容'
                        : null,
                  ),
                  const SizedBox(height: ZhishiSpacing.sm),
                  DropdownButtonFormField<QuestionType>(
                    initialValue: _type,
                    decoration: const InputDecoration(labelText: '题型'),
                    items: QuestionType.values
                        .map((type) => DropdownMenuItem(
                            value: type, child: Text(type.label)))
                        .toList(),
                    onChanged: (value) =>
                        setState(() => _type = value ?? _type),
                  ),
                  const SizedBox(height: ZhishiSpacing.sm),
                  TextFormField(
                    controller: _answerController,
                    decoration: const InputDecoration(labelText: '正确答案'),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? '请输入正确答案'
                        : null,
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
                  Text('解析与分类', style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: ZhishiSpacing.sm),
                  TextFormField(
                    controller: _analysisController,
                    minLines: 3,
                    maxLines: 7,
                    decoration: const InputDecoration(
                        labelText: '解析', alignLabelWithHint: true),
                  ),
                  const SizedBox(height: ZhishiSpacing.sm),
                  DropdownButtonFormField<Difficulty>(
                    initialValue: _difficulty,
                    decoration: const InputDecoration(labelText: '难度'),
                    items: Difficulty.values
                        .map((difficulty) => DropdownMenuItem(
                            value: difficulty, child: Text(difficulty.label)))
                        .toList(),
                    onChanged: (value) =>
                        setState(() => _difficulty = value ?? _difficulty),
                  ),
                  const SizedBox(height: ZhishiSpacing.sm),
                  TextFormField(
                      controller: _tagsController,
                      decoration: const InputDecoration(labelText: '标签')),
                  const SizedBox(height: ZhishiSpacing.sm),
                  TextFormField(
                      controller: _chapterController,
                      decoration: const InputDecoration(labelText: '章节')),
                ],
              ),
            ),
            const SizedBox(height: ZhishiSpacing.lg),
            FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.check),
              label: const Text('保存'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final source = widget.question;
    final question = Question(
      id: source?.id,
      content: _contentController.text.trim(),
      type: _type,
      answer: _answerController.text.trim(),
      analysis: _analysisController.text.trim(),
      difficulty: _difficulty,
      tags: _tagsController.text
          .split(RegExp(r'[,，、]'))
          .map((tag) => tag.trim())
          .where((tag) => tag.isNotEmpty)
          .toList(),
      chapter: _chapterController.text.trim(),
      createdAt: source?.createdAt,
      updatedAt: DateTime.now().millisecondsSinceEpoch,
    );
    try {
      if (source == null) {
        await QuestionRepository.instance.insertQuestion(question);
      } else {
        await QuestionRepository.instance.updateQuestion(question);
      }
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('保存失败：$error')));
    }
  }
}
