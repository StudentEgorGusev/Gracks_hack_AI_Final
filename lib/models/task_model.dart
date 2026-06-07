import 'dart:math';
import '../data/task_data_parser.dart';

enum TaskType {
  swipe,        // Свайп влево/вправо
  multiChoice,  // Выбор правильного ответа
  fillInBlank,  // Дополни текст — выбор пропущенного слова
  theory        // Теория/объяснение (без проверки)
}

/// Описание одного пропуска в задании «Дополни текст».
/// Каждый пропуск (___) в тексте имеет свой набор вариантов и правильный ответ.
class BlankOption {
  final List<String> options;
  final int correctIndex;

  const BlankOption({required this.options, required this.correctIndex});
}

class SubTask {
  final String question;
  final TaskType type;
  final List<String>? options;
  final int? correctOptionIndex;
  final bool? correctSwipeRight;
  final String? explanation; // Объяснение при неправильном ответе
  final String? theoryText;  // Текст теории
  final String? textWithBlank; // Текст с пропуском (для fillInBlank), символ ___ обозначает пропуск
  final List<BlankOption>? blanks; // Список пропусков с вариантами (для fillInBlank с несколькими ___)
  final String? swipeLeftLabel;  // Подпись левого свайпа (по умолчанию ДОВЕРЯЮ)
  final String? swipeRightLabel; // Подпись правого свайпа (по умолчанию НЕ ДОВЕРЯЮ)
  final String? imagePath;       // Путь к картинке задания (null = без картинки)
  final List<String>? optionImages; // Картинки вариантов ответа (для multiChoice с картинками)
  bool isAnswered;
  bool? wasCorrect;

  SubTask({
    required this.question,
    required this.type,
    this.options,
    this.correctOptionIndex,
    this.correctSwipeRight,
    this.explanation,
    this.theoryText,
    this.textWithBlank,
    this.blanks,
    this.swipeLeftLabel,
    this.swipeRightLabel,
    this.imagePath,
    this.optionImages,
    this.isAnswered = false,
    this.wasCorrect,
  });
}

class Task {
  final String id;
  final int number;
  final String title;
  final List<SubTask> subTasks;
  bool isCompleted;
  int stars; // 0-3 звезды

  Task({
    required this.id,
    required this.number,
    required this.title,
    required this.subTasks,
    this.isCompleted = false,
    this.stars = 0,
  });

  // Подсчёт звёзд на основе правильных ответов
  void calculateStars() {
    // Считаем только задания с проверкой (не теорию)
    final gradedTasks = subTasks.where((s) => s.type != TaskType.theory).toList();
    
    if (gradedTasks.isEmpty) {
      stars = 3; // Если только теория - автоматически 3 звезды
      isCompleted = true;
      return;
    }
    
    final correctCount = gradedTasks.where((s) => s.wasCorrect == true).length;
    final total = gradedTasks.length;
    final percentage = correctCount / total;
    
    if (percentage == 0) {
      stars = 0;
    } else if (percentage < 0.5) {
      stars = 1;
    } else if (percentage < 1.0) {
      stars = 2;
    } else {
      stars = 3;
    }
    
    isCompleted = true;
  }

  String getResultMessage() {
    switch (stars) {
      case 0:
        return 'НЕ СДАВАЙСЯ!';
      case 1:
        return 'НЕПЛОХО!';
      case 2:
        return 'ВСЕ ВЕРНО!';
      case 3:
        return 'ОТЛИЧНО!';
      default:
        return '';
    }
  }

  bool get isHappy => stars >= 2;

  // Генерация заданий для планеты
  static List<Task> generateForPlanet(String planetId, int count) {
    // Пробуем загрузить из файла данных (planet_tasks_data.dart)
    final parsed = parseTasksForPlanet(planetId);
    if (parsed.isNotEmpty) return parsed;

    // Для планет без готового контента — заглушка
    return _generatePlaceholderTasks(planetId, count);
  }

  // Заглушка для планет без готового контента
  static List<Task> _generatePlaceholderTasks(String planetId, int count) {
    final random = Random();
    final tasks = <Task>[];

    final taskTypes = [TaskType.swipe, TaskType.multiChoice, TaskType.fillInBlank];

    for (int i = 0; i < count; i++) {
      final subTasks = <SubTask>[];
      final taskType = taskTypes[i % taskTypes.length];
      final subTaskCount = 3 + random.nextInt(3);

      for (int j = 0; j < subTaskCount; j++) {
        if (taskType == TaskType.swipe) {
          subTasks.add(SubTask(
            question: 'Утверждение ${j + 1}: Доверяешь ли ты ему?',
            type: TaskType.swipe,
            correctSwipeRight: random.nextBool(),
            explanation: 'Это объяснение почему ответ был неверным.',
          ));
        } else if (taskType == TaskType.multiChoice) {
          subTasks.add(SubTask(
            question: 'Вопрос ${j + 1}: Выберите правильный вариант',
            type: TaskType.multiChoice,
            options: ['Вариант A', 'Вариант B', 'Вариант C', 'Вариант D'],
            correctOptionIndex: random.nextInt(4),
            explanation: 'Правильный ответ был другим.',
          ));
        } else {
          subTasks.add(SubTask(
            question: 'Дополни текст',
            type: TaskType.fillInBlank,
            textWithBlank: 'Интернет — это огромная глобальная ___, в которой миллиарды компьютеров связаны друг с другом.',
            blanks: [
              BlankOption(options: ['сеть', 'игра', 'программа', 'приложение'], correctIndex: 0),
            ],
            explanation: 'Интернет — это глобальная сеть.',
          ));
        }
      }

      subTasks.add(SubTask(
        question: 'ОБЪЯСНЕНИЕ',
        type: TaskType.theory,
        theoryText: 'Это было задание-заглушка. Контент будет добавлен позже.',
      ));

      tasks.add(Task(
        id: '${planetId}_task_$i',
        number: i + 1,
        title: '${i + 1} ЗАДАНИЕ',
        subTasks: subTasks,
      ));
    }

    return tasks;
  }
}
