class AnswerKey {
  AnswerKey({
    required this.questionCount,
    required this.choices,
    required this.bookletTypes,
    required this.answersByBooklet,
  });

  final int questionCount;
  final List<String> choices; // e.g., [A,B,C,D,E]
  final List<String> bookletTypes; // e.g., [A,B]
  final Map<String, List<String?>> answersByBooklet; // booklet -> list of choice or null
}

class StudentResult {
  StudentResult({
    required this.studentNumber,
    required this.bookletType,
    required this.selections, // per question selected choice
    required this.correctCount,
    required this.wrongCount,
    required this.emptyCount,
  });

  final String studentNumber;
  final String bookletType;
  final List<String?> selections;
  final int correctCount;
  final int wrongCount;
  final int emptyCount;
}

class OmrTemplate {
  OmrTemplate({
    required this.name,
    required this.version,
    required this.imageDpi,
  });

  final String name;
  final int version;
  final int imageDpi;
}


