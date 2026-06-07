import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/learning_mistake.dart';

class StorageService {
  static const String _introSeenKey = 'intro_seen';
  static const String _taskProgressKey = 'task_progress';
  static const String _taskMistakesKey = 'task_mistakes';
  static const String _narrativeSeenPrefix = 'narrative_seen_';

  Future<bool> hasSeenIntro() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_introSeenKey) ?? false;
  }

  Future<void> setIntroSeen() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_introSeenKey, true);
  }

  // Сохранение прогресса по заданию
  Future<void> saveTaskProgress(String taskId, bool isCompleted, int stars) async {
    final prefs = await SharedPreferences.getInstance();
    final progressJson = prefs.getString(_taskProgressKey);
    Map<String, dynamic> progress = {};

    if (progressJson != null) {
      progress = json.decode(progressJson) as Map<String, dynamic>;
    }

    progress[taskId] = {
      'isCompleted': isCompleted,
      'stars': stars,
    };

    await prefs.setString(_taskProgressKey, json.encode(progress));
  }

  // Загрузка прогресса по заданию
  Future<Map<String, dynamic>?> getTaskProgress(String taskId) async {
    final prefs = await SharedPreferences.getInstance();
    final progressJson = prefs.getString(_taskProgressKey);

    if (progressJson == null) return null;

    final progress = json.decode(progressJson) as Map<String, dynamic>;
    return progress[taskId] as Map<String, dynamic>?;
  }

  // Загрузка всего прогресса
  Future<Map<String, dynamic>> getAllTaskProgress() async {
    final prefs = await SharedPreferences.getInstance();
    final progressJson = prefs.getString(_taskProgressKey);

    if (progressJson == null) return {};

    return json.decode(progressJson) as Map<String, dynamic>;
  }



  // Сохранение ошибок, допущенных в конкретном задании, для ИИ-разбора
  Future<void> saveTaskMistakes(String taskId, List<LearningMistake> mistakes) async {
    final prefs = await SharedPreferences.getInstance();
    final mistakesJson = prefs.getString(_taskMistakesKey);
    Map<String, dynamic> allMistakes = {};

    if (mistakesJson != null) {
      allMistakes = json.decode(mistakesJson) as Map<String, dynamic>;
    }

    allMistakes[taskId] = mistakes.map((mistake) => mistake.toJson()).toList();
    await prefs.setString(_taskMistakesKey, json.encode(allMistakes));
  }

  // Загрузка ошибок для ИИ-разбора задания
  Future<List<LearningMistake>> getTaskMistakes(String taskId) async {
    final prefs = await SharedPreferences.getInstance();
    final mistakesJson = prefs.getString(_taskMistakesKey);

    if (mistakesJson == null) return [];

    try {
      final allMistakes = json.decode(mistakesJson) as Map<String, dynamic>;
      final taskMistakes = allMistakes[taskId] as List<dynamic>?;
      if (taskMistakes == null) return [];

      return taskMistakes
          .whereType<Map>()
          .map((item) => LearningMistake.fromJson(Map<String, dynamic>.from(item)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  // Проверяем, видел ли пользователь нарратив для планеты
  Future<bool> hasSeenNarrative(String planetId) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('$_narrativeSeenPrefix$planetId') ?? false;
  }

  // Отмечаем нарратив планеты как просмотренный
  Future<void> setNarrativeSeen(String planetId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('$_narrativeSeenPrefix$planetId', true);
  }

  // Сбрасываем весь прогресс
  Future<void> resetAll() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }
}