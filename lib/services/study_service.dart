import '../models/practice_mode.dart';
import '../models/question.dart';
import '../models/study_stats.dart';
import '../models/wrong_question.dart';
import '../repositories/question_repository.dart';

class StudyService {
  StudyService._();

  static final StudyService instance = StudyService._();

  Future<List<Question>> questionsForMode(PracticeMode mode, int limit) {
    return QuestionRepository.instance.getPracticeQuestions(mode, limit);
  }

  Future<void> recordAnswer({
    required Question question,
    required String selectedAnswer,
    required bool isCorrect,
    required int durationSeconds,
    required PracticeMode mode,
  }) {
    return QuestionRepository.instance.recordAnswer(
      question: question,
      selectedAnswer: selectedAnswer,
      isCorrect: isCorrect,
      durationSeconds: durationSeconds,
      mode: mode,
    );
  }

  Future<List<WrongQuestionDetail>> wrongQuestions({WrongStatus? status}) {
    return QuestionRepository.instance.getWrongQuestions(status: status);
  }

  Future<StudySummary> summary() => QuestionRepository.instance.getStudySummary();
}
