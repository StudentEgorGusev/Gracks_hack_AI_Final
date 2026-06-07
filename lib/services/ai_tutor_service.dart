import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/ai_config.dart';
import '../models/ai_tutor_response.dart';
import '../models/learning_mistake.dart';
import '../models/planet_model.dart';
import '../models/task_model.dart';

class AiTutorException implements Exception {
  final String message;

  const AiTutorException(this.message);

  @override
  String toString() => message;
}

class AiTutorService {
  final http.Client _client;
  final String _baseUrl;

  AiTutorService({http.Client? client, String? baseUrl})
      : _client = client ?? http.Client(),
        _baseUrl = baseUrl ?? AiConfig.baseUrl;

  Future<AiTutorResponse> explainTask({
    required Planet planet,
    required Task task,
    required List<LearningMistake> mistakes,
    int childAge = 8,
  }) async {
    final uri = Uri.parse('${_baseUrl.replaceAll(RegExp(r'/$'), '')}/explain');

    final body = <String, dynamic>{
      'child_age': childAge,
      'planet': {
        'id': planet.id,
        'name': planet.name,
        'description': planet.description,
      },
      'task': {
        'id': task.id,
        'number': task.number,
        'title': task.title,
      },
      'mistakes': mistakes.map((mistake) => mistake.toApiJson()).toList(),
      'task_context': _buildTaskContext(task),
    };

    http.Response response;
    try {
      response = await _client
          .post(
            uri,
            headers: const {'Content-Type': 'application/json; charset=utf-8'},
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 45));
    } on TimeoutException {
      throw const AiTutorException(
        'ИИ-помощник долго думает. Проверь, что backend запущен, и попробуй ещё раз.',
      );
    } catch (_) {
      throw const AiTutorException(
        'Не получилось подключиться к ИИ-помощнику. Запусти backend и проверь адрес AI_TUTOR_BASE_URL.',
      );
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw AiTutorException(_extractError(response));
    }

    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      return AiTutorResponse.fromJson(decoded);
    } catch (_) {
      throw const AiTutorException('ИИ-помощник прислал ответ в неожиданном формате.');
    }
  }

  List<Map<String, dynamic>> _buildTaskContext(Task task) {
    return task.subTasks
        .where((subTask) => subTask.type != TaskType.theory)
        .map((subTask) => {
              'question': subTask.question,
              'task_type': subTask.type.name,
              'correct_answer': _correctAnswerFor(subTask),
              'base_explanation': subTask.explanation,
            })
        .toList();
  }

  String? _correctAnswerFor(SubTask subTask) {
    switch (subTask.type) {
      case TaskType.multiChoice:
        final options = subTask.options;
        final index = subTask.correctOptionIndex;
        if (options == null || index == null || index < 0 || index >= options.length) {
          return null;
        }
        return options[index];
      case TaskType.swipe:
        final correctSwipeRight = subTask.correctSwipeRight;
        if (correctSwipeRight == null) return null;
        return correctSwipeRight
            ? (subTask.swipeRightLabel ?? 'НЕ ДОВЕРЯЮ')
            : (subTask.swipeLeftLabel ?? 'ДОВЕРЯЮ');
      case TaskType.fillInBlank:
        final blanks = subTask.blanks;
        if (blanks == null) return null;
        return blanks
            .map((blank) => blank.options[blank.correctIndex])
            .join('; ');
      case TaskType.theory:
        return null;
    }
  }

  String _extractError(http.Response response) {
    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is Map<String, dynamic>) {
        final detail = decoded['detail'];
        if (detail is String && detail.isNotEmpty) return detail;
      }
    } catch (_) {
      // ignore and use fallback
    }
    return 'ИИ-помощник вернул ошибку ${response.statusCode}.';
  }
}
