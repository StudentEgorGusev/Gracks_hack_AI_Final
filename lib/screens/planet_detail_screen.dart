import 'package:flutter/material.dart';
import '../models/planet_model.dart';

class PlanetDetailScreen extends StatelessWidget {
  final Planet planet;

  const PlanetDetailScreen({super.key, required this.planet});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(planet.name),
        backgroundColor: const Color(0xFF2d1b4e),
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF1a0b2e),
              Color(0xFF2d1b4e),
            ],
          ),
        ),
        child: ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: planet.totalTasks,
          itemBuilder: (context, index) {
            final taskNumber = index + 1;
            final isCompleted = index < planet.completedTasks;

            return Card(
              color: Colors.white.withValues(alpha: 0.1),
              margin: const EdgeInsets.only(bottom: 12),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: isCompleted ? Colors.green : Colors.grey,
                  child: isCompleted
                      ? const Icon(Icons.check, color: Colors.white)
                      : Text('$taskNumber'),
                ),
                title: Text(
                  'Задание $taskNumber',
                  style: const TextStyle(color: Colors.white),
                ),
                subtitle: Text(
                  isCompleted ? 'Завершено' : 'Не пройдено',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.6),
                  ),
                ),
                trailing: const Icon(Icons.arrow_forward_ios,
                    color: Colors.white),
                onTap: () {
                  // TODO: Открыть экран задания
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Экран задания - в разработке'),
                    ),
                  );
                },
              ),
            );
          },
        ),
      ),
    );
  }
}