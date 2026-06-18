enum WrongStatus { notMastered, mastered }

extension WrongStatusX on WrongStatus {
  String get dbValue => switch (this) {
        WrongStatus.notMastered => 'not_mastered',
        WrongStatus.mastered => 'mastered',
      };

  String get label => switch (this) {
        WrongStatus.notMastered => '未掌握',
        WrongStatus.mastered => '已掌握',
      };

  static WrongStatus fromText(String value) {
    return value == 'mastered' || value == '已掌握' ? WrongStatus.mastered : WrongStatus.notMastered;
  }
}

class WrongQuestionEntry {
  const WrongQuestionEntry({
    required this.questionId,
    required this.status,
    required this.wrongCount,
    required this.lastWrongAt,
    required this.reviewAt,
  });

  final int questionId;
  final WrongStatus status;
  final int wrongCount;
  final int lastWrongAt;
  final int reviewAt;

  factory WrongQuestionEntry.fromMap(Map<String, Object?> map) {
    final mastered = (map['mastered'] as int?) ?? 0;
    return WrongQuestionEntry(
      questionId: map['question_id'] as int,
      status: mastered == 1 ? WrongStatus.mastered : WrongStatus.notMastered,
      wrongCount: (map['wrong_count'] as int?) ?? 1,
      lastWrongAt: (map['last_wrong_at'] as int?) ?? 0,
      reviewAt: (map['review_at'] as int?) ?? 0,
    );
  }
}
