class Validators {
  static String? requiredText(String? value, String label) {
    return value == null || value.trim().isEmpty ? '请输入$label' : null;
  }

  static bool isSupportedQuestionFile(String extension) {
    return ['xlsx', 'txt', 'docx', 'doc'].contains(extension.toLowerCase().replaceFirst('.', ''));
  }
}
