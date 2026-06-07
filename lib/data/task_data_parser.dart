import '../models/task_model.dart';
import 'planet_tasks_data.dart';

/// Конвертирует данные из удобного формата [planetTasksData]
/// в список объектов [Task] для указанной планеты.
///
/// Если для планеты нет данных — возвращает пустой список.
List<Task> parseTasksForPlanet(String planetId) {
  final rawTasks = planetTasksData[planetId];
  if (rawTasks == null || rawTasks.isEmpty) return [];

  final tasks = <Task>[];

  for (int i = 0; i < rawTasks.length; i++) {
    final rawTask = rawTasks[i];
    final rawSubTasks = rawTask['задания'] as List<Map<String, dynamic>>? ?? [];
    final theory = rawTask['теория'] as String?;

    final subTasks = <SubTask>[];

    for (final raw in rawSubTasks) {
      final type = raw['тип'] as String;

      switch (type) {
        case 'выбор':
          final options = List<String>.from(raw['варианты'] as List);
          final answerText = raw['ответ'] as String;
          final correctIndex = options.indexOf(answerText);
          final rawOptionImages = raw['картинки_вариантов'] as List?;

          subTasks.add(SubTask(
            question: raw['вопрос'] as String,
            type: TaskType.multiChoice,
            options: options,
            correctOptionIndex: correctIndex >= 0 ? correctIndex : 0,
            explanation: raw['пояснение'] as String?,
            imagePath: raw['картинка'] as String?,
            optionImages: rawOptionImages != null
                ? List<String>.from(rawOptionImages)
                : null,
          ));
          break;

        case 'свайп':
          final answer = raw['ответ'] as String;

          subTasks.add(SubTask(
            question: raw['вопрос'] as String,
            type: TaskType.swipe,
            correctSwipeRight: answer == 'вправо',
            swipeLeftLabel: raw['влево'] as String?,
            swipeRightLabel: raw['вправо'] as String?,
            explanation: raw['пояснение'] as String?,
            imagePath: raw['картинка'] as String?,
          ));
          break;

        case 'дополни':
          final rawBlanks = raw['пропуски'] as List<Map<String, dynamic>>;
          final blanks = rawBlanks.map((b) {
            final options = List<String>.from(b['варианты'] as List);
            final answerText = b['ответ'] as String;
            final correctIndex = options.indexOf(answerText);
            return BlankOption(
              options: options,
              correctIndex: correctIndex >= 0 ? correctIndex : 0,
            );
          }).toList();

          subTasks.add(SubTask(
            question: 'Дополни текст',
            type: TaskType.fillInBlank,
            textWithBlank: raw['текст'] as String,
            blanks: blanks,
            explanation: raw['пояснение'] as String?,
          ));
          break;
      }
    }

    // Добавляем теорию в конец задания
    if (theory != null) {
      subTasks.add(SubTask(
        question: 'ОБЪЯСНЕНИЕ',
        type: TaskType.theory,
        theoryText: theory,
      ));
    }

    tasks.add(Task(
      id: '${planetId}_task_$i',
      number: i + 1,
      title: '${i + 1} ЗАДАНИЕ',
      subTasks: subTasks,
    ));
  }

  return tasks;
}
