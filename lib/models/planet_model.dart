import 'task_model.dart';

class Planet {
  final String id;
  final String name;
  final String description;
  final String color;
  final int totalTasks;
  int completedTasks;
  late List<Task> tasks;

  Planet({
    required this.id,
    required this.name,
    required this.description,
    required this.color,
    required this.totalTasks,
    this.completedTasks = 0,
  }) {
    tasks = Task.generateForPlanet(id, totalTasks);
  }

  double get progress => totalTasks > 0 ? completedTasks / totalTasks : 0;
  bool get isCompleted => completedTasks >= totalTasks;

  void completeTask(int taskIndex) {
    if (taskIndex >= 0 && taskIndex < tasks.length && !tasks[taskIndex].isCompleted) {
      tasks[taskIndex].isCompleted = true;
      completedTasks++;
    }
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'description': description,
    'color': color,
    'totalTasks': totalTasks,
    'completedTasks': completedTasks,
  };

  factory Planet.fromJson(Map<String, dynamic> json) => Planet(
    id: json['id'],
    name: json['name'],
    description: json['description'],
    color: json['color'],
    totalTasks: json['totalTasks'],
    completedTasks: json['completedTasks'] ?? 0,
  );
}
