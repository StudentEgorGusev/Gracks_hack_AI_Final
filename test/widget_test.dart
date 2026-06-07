import 'package:flutter_test/flutter_test.dart';

import 'package:education_game/models/ai_tutor_response.dart';
import 'package:education_game/models/learning_mistake.dart';
import 'package:education_game/models/task_model.dart';

void main() {
  test('LearningMistake serializes to backend API contract', () {
    const mistake = LearningMistake(
      planetId: 'factonium',
      planetName: 'Фактониум',
      taskId: 'factonium_task_1',
      taskTitle: '1 ЗАДАНИЕ',
      taskNumber: 1,
      subTaskIndex: 0,
      taskType: TaskType.multiChoice,
      question: 'Что можно проверить?',
      selectedAnswer: 'Мнение',
      correctAnswer: 'Факт',
      baseExplanation: 'Факт можно доказать.',
    );

    final json = mistake.toApiJson();

    expect(json['question'], 'Что можно проверить?');
    expect(json['task_type'], 'multiChoice');
    expect(json['selected_answer'], 'Мнение');
    expect(json['correct_answer'], 'Факт');
    expect(json['base_explanation'], 'Факт можно доказать.');
  });

  test('AiTutorResponse parses backend JSON', () {
    final response = AiTutorResponse.fromJson({
      'title': 'Разбор с Grax',
      'summary': 'Ошибки помогают учиться.',
      'theory_blocks': ['Факт можно проверить.'],
      'practice_tips': ['Читай вопрос до конца.'],
      'mini_quiz': {
        'question': 'Что можно проверить?',
        'options': ['Факт', 'Мнение'],
        'correct_answer': 'Факт',
      },
      'provider': 'mock',
      'model': 'rule-based-demo',
      'latency_ms': 12,
    });

    expect(response.title, 'Разбор с Grax');
    expect(response.theoryBlocks.single, 'Факт можно проверить.');
    expect(response.practiceTips.single, 'Читай вопрос до конца.');
    expect(response.miniQuiz.correctAnswer, 'Факт');
    expect(response.provider, 'mock');
    expect(response.latencyMs, 12);
  });
}
