enum PracticeMode { sequential, random, wrong, exam }

extension PracticeModeX on PracticeMode {
  String get dbValue => switch (this) {
        PracticeMode.sequential => 'sequential',
        PracticeMode.random => 'random',
        PracticeMode.wrong => 'wrong',
        PracticeMode.exam => 'exam',
      };

  String get label => switch (this) {
        PracticeMode.sequential => '顺序练习',
        PracticeMode.random => '随机练习',
        PracticeMode.wrong => '错题重练',
        PracticeMode.exam => '模拟考试',
      };

  String get shortLabel => switch (this) {
        PracticeMode.sequential => '顺序',
        PracticeMode.random => '随机',
        PracticeMode.wrong => '错题',
        PracticeMode.exam => '考试',
      };
}
