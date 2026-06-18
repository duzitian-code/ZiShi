class DailyStat {
  const DailyStat({
    required this.date,
    required this.questionCount,
    required this.correctCount,
    required this.durationSeconds,
  });

  final String date;
  final int questionCount;
  final int correctCount;
  final int durationSeconds;

  double get correctRate => questionCount == 0 ? 0 : correctCount / questionCount;

  factory DailyStat.fromMap(Map<String, Object?> map) {
    return DailyStat(
      date: (map['date'] as String?) ?? '',
      questionCount: (map['question_count'] as int?) ?? 0,
      correctCount: (map['correct_count'] as int?) ?? 0,
      durationSeconds: (map['duration_seconds'] as int?) ?? 0,
    );
  }
}

class DistributionItem {
  const DistributionItem({required this.label, required this.count});

  final String label;
  final int count;
}

class StudySummary {
  const StudySummary({
    required this.today,
    required this.totalQuestionCount,
    required this.totalCorrectCount,
    required this.totalDurationSeconds,
    required this.dailyStats,
    required this.wrongByDifficulty,
    required this.wrongByChapter,
  });

  final DailyStat today;
  final int totalQuestionCount;
  final int totalCorrectCount;
  final int totalDurationSeconds;
  final List<DailyStat> dailyStats;
  final List<DistributionItem> wrongByDifficulty;
  final List<DistributionItem> wrongByChapter;

  double get totalCorrectRate => totalQuestionCount == 0 ? 0 : totalCorrectCount / totalQuestionCount;
}
