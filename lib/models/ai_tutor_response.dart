class AiTutorMiniQuiz {
  final String question;
  final List<String> options;
  final String correctAnswer;

  const AiTutorMiniQuiz({
    required this.question,
    required this.options,
    required this.correctAnswer,
  });

  factory AiTutorMiniQuiz.fromJson(Map<String, dynamic> json) {
    return AiTutorMiniQuiz(
      question: json['question'] as String? ?? 'Что поможет ответить правильно?',
      options: (json['options'] as List<dynamic>? ?? const [])
          .map((value) => value.toString())
          .toList(),
      correctAnswer: json['correct_answer'] as String? ?? '',
    );
  }
}

class AiTutorResponse {
  final String title;
  final String summary;
  final List<String> theoryBlocks;
  final List<String> practiceTips;
  final AiTutorMiniQuiz miniQuiz;
  final String provider;
  final String model;
  final int latencyMs;

  const AiTutorResponse({
    required this.title,
    required this.summary,
    required this.theoryBlocks,
    required this.practiceTips,
    required this.miniQuiz,
    required this.provider,
    required this.model,
    required this.latencyMs,
  });

  factory AiTutorResponse.fromJson(Map<String, dynamic> json) {
    return AiTutorResponse(
      title: json['title'] as String? ?? 'Разбор с Grax',
      summary: json['summary'] as String? ?? '',
      theoryBlocks: (json['theory_blocks'] as List<dynamic>? ?? const [])
          .map((value) => value.toString())
          .toList(),
      practiceTips: (json['practice_tips'] as List<dynamic>? ?? const [])
          .map((value) => value.toString())
          .toList(),
      miniQuiz: AiTutorMiniQuiz.fromJson(
        json['mini_quiz'] as Map<String, dynamic>? ?? const {},
      ),
      provider: json['provider'] as String? ?? 'unknown',
      model: json['model'] as String? ?? 'unknown',
      latencyMs: json['latency_ms'] as int? ?? 0,
    );
  }
}
