import 'package:appmetrica_plugin/appmetrica_plugin.dart';

class AnalyticsService {
  static const String _apiKey = '5738015d-3987-40a5-ba1f-2d7e2d8a9075';

  /// Инициализация AppMetrica. Вызывать один раз при старте приложения.
  static Future<void> init() async {
    await AppMetrica.activate(
      AppMetricaConfig(_apiKey,
        logs: false,
        sessionTimeout: 120,
        firstActivationAsUpdate: false,
      ),
    );
  }

  /// Пользователь открыл приложение
  static void appOpened() {
    AppMetrica.reportEvent('app_opened');
  }

  /// Пользователь прошёл интро
  static void introCompleted() {
    AppMetrica.reportEvent('intro_completed');
  }

  /// Пользователь открыл планету (нажал на неё)
  static void planetOpened(String planetId, String planetName) {
    AppMetrica.reportEventWithMap('planet_opened', {
      'planet_id': planetId,
      'planet_name': planetName,
    });
  }

  /// Пользователь начал задание
  static void taskStarted(String planetId, String taskId, int taskNumber) {
    AppMetrica.reportEventWithMap('task_started', {
      'planet_id': planetId,
      'task_id': taskId,
      'task_number': taskNumber.toString(),
    });
  }

  /// Пользователь завершил задание
  static void taskCompleted(String planetId, String taskId, int taskNumber, int stars) {
    AppMetrica.reportEventWithMap('task_completed', {
      'planet_id': planetId,
      'task_id': taskId,
      'task_number': taskNumber.toString(),
      'stars': stars.toString(),
    });
  }

  /// Пользователь полностью прошёл планету
  static void planetCompleted(String planetId, String planetName, int totalStars) {
    AppMetrica.reportEventWithMap('planet_completed', {
      'planet_id': planetId,
      'planet_name': planetName,
      'total_stars': totalStars.toString(),
    });
  }

  /// Ответ на подзадание
  static void subtaskAnswered(String taskId, String subtaskType, bool correct) {
    AppMetrica.reportEventWithMap('subtask_answered', {
      'task_id': taskId,
      'subtask_type': subtaskType,
      'correct': correct.toString(),
    });
  }

  /// Просмотр блока нарратива/теории
  static void narrativeViewed(String planetId, String type, int blockIndex) {
    AppMetrica.reportEventWithMap('narrative_viewed', {
      'planet_id': planetId,
      'type': type,
      'block_index': blockIndex.toString(),
    });
  }

  /// Завершение последовательности нарратива/теории
  static void narrativeSequenceCompleted(String planetId) {
    AppMetrica.reportEventWithMap('narrative_sequence_completed', {
      'planet_id': planetId,
    });
  }
}
