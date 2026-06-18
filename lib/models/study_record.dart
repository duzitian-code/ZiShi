import 'practice_mode.dart';

class StudyRecord {
  const StudyRecord({
    this.id,
    required this.questionId,
    required this.isCorrect,
    required this.selectedAnswer,
    required this.answerTime,
    required this.mode,
    required this.createdAt,
  });

  final int? id;
  final int questionId;
  final bool isCorrect;
  final String selectedAnswer;
  final int answerTime;
  final PracticeMode mode;
  final int createdAt;

  factory StudyRecord.fromMap(Map<String, Object?> map) {
    return StudyRecord(
      id: map['id'] as int?,
      questionId: map['question_id'] as int,
      isCorrect: (map['is_correct'] as int? ?? 0) == 1,
      selectedAnswer: (map['selected_answer'] as String?) ?? '',
      answerTime: (map['answer_time'] as int?) ?? 0,
      mode: PracticeMode.values.firstWhere(
        (mode) => mode.dbValue == map['mode'],
        orElse: () => PracticeMode.sequential,
      ),
      createdAt: (map['created_at'] as int?) ?? 0,
    );
  }
}
