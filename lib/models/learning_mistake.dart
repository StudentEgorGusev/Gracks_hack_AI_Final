import 'task_model.dart';

class LearningMistake {
  final String planetId;
  final String planetName;
  final String taskId;
  final String taskTitle;
  final int taskNumber;
  final int subTaskIndex;
  final TaskType taskType;
  final String question;
  final String selectedAnswer;
  final String correctAnswer;
  final String? baseExplanation;

  const LearningMistake({
    required this.planetId,
    required this.planetName,
    required this.taskId,
    required this.taskTitle,
    required this.taskNumber,
    required this.subTaskIndex,
    required this.taskType,
    required this.question,
    required this.selectedAnswer,
    required this.correctAnswer,
    this.baseExplanation,
  });

  Map<String, dynamic> toJson() => {
        'planetId': planetId,
        'planetName': planetName,
        'taskId': taskId,
        'taskTitle': taskTitle,
        'taskNumber': taskNumber,
        'subTaskIndex': subTaskIndex,
        'taskType': taskType.name,
        'question': question,
        'selectedAnswer': selectedAnswer,
        'correctAnswer': correctAnswer,
        'baseExplanation': baseExplanation,
      };

  Map<String, dynamic> toApiJson() => {
        'question': question,
        'task_type': taskType.name,
        'selected_answer': selectedAnswer,
        'correct_answer': correctAnswer,
        'base_explanation': baseExplanation,
      };

  factory LearningMistake.fromJson(Map<String, dynamic> json) {
    return LearningMistake(
      planetId: json['planetId'] as String? ?? '',
      planetName: json['planetName'] as String? ?? '',
      taskId: json['taskId'] as String? ?? '',
      taskTitle: json['taskTitle'] as String? ?? '',
      taskNumber: json['taskNumber'] as int? ?? 0,
      subTaskIndex: json['subTaskIndex'] as int? ?? 0,
      taskType: _taskTypeFromName(json['taskType'] as String?),
      question: json['question'] as String? ?? '',
      selectedAnswer: json['selectedAnswer'] as String? ?? '',
      correctAnswer: json['correctAnswer'] as String? ?? '',
      baseExplanation: json['baseExplanation'] as String?,
    );
  }

  static TaskType _taskTypeFromName(String? name) {
    for (final type in TaskType.values) {
      if (type.name == name) return type;
    }
    return TaskType.multiChoice;
  }
}
