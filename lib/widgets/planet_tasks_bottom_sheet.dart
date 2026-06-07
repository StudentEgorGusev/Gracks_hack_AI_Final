import 'package:flutter/material.dart';
import '../models/planet_model.dart';
import '../models/task_model.dart';
import '../models/learning_mistake.dart';
import '../models/narrative_model.dart';
import '../data/narrative_data_parser.dart';
import '../screens/ai_tutor_screen.dart';
import '../services/storage_service.dart';
import '../services/analytics_service.dart';
import 'swipe_task_widget.dart';
import 'multi_choice_task_widget.dart';
import 'fill_in_blank_task_widget.dart';
import 'theory_widget.dart';
import 'narrative_block_widget.dart';
import 'custom_button.dart';

enum _PlanetPhase {
  loading,
  startNarrative,
  theory,
  taskList,
  taskActive,
  aiTutor,
  endNarrative,
}

class PlanetTasksBottomSheet extends StatefulWidget {
  final Planet planet;
  final String planetImage;
  final void Function(String taskId, int stars) onTaskCompleted;

  const PlanetTasksBottomSheet({
    super.key,
    required this.planet,
    required this.planetImage,
    required this.onTaskCompleted,
  });

  @override
  State<PlanetTasksBottomSheet> createState() => _PlanetTasksBottomSheetState();
}

class _PlanetTasksBottomSheetState extends State<PlanetTasksBottomSheet> {
  final StorageService _storage = StorageService();

  // Фаза
  _PlanetPhase _phase = _PlanetPhase.loading;

  // Нарратив/теория
  PlanetNarrative? _narrative;
  int _narrativeBlockIndex = 0;

  // Задания
  int? _currentTaskIndex;
  int _currentSubTaskIndex = 0;
  int _correctAnswersInTask = 0;
  int _totalGradedInTask = 0;
  bool _showSwipeAlert = false;
  bool _swipeAlertShownForCurrentTask = false;
  List<LearningMistake> _currentTaskMistakes = [];
  int? _aiTutorTaskIndex;
  List<LearningMistake> _aiTutorMistakes = [];

  @override
  void initState() {
    super.initState();
    _initPhase();
  }

  Future<void> _initPhase() async {
    _narrative = parseNarrativeForPlanet(widget.planet.id);

    if (_narrative != null && _narrative!.startNarratives.isNotEmpty) {
      final hasSeen = await _storage.hasSeenNarrative(widget.planet.id);
      if (!hasSeen) {
        setState(() {
          _phase = _PlanetPhase.startNarrative;
          _narrativeBlockIndex = 0;
        });
        AnalyticsService.narrativeViewed(widget.planet.id, 'start', 0);
        return;
      }
    }

    setState(() {
      _phase = _PlanetPhase.taskList;
    });
  }

  // ─── Навигация по стартовому нарративу ───

  void _advanceStartNarrative() {
    final blocks = _narrative!.startNarratives;
    if (_narrativeBlockIndex < blocks.length - 1) {
      setState(() {
        _narrativeBlockIndex++;
      });
      AnalyticsService.narrativeViewed(
          widget.planet.id, 'start', _narrativeBlockIndex);
    } else {
      // Переходим к теории, если есть
      if (_narrative!.theoryBlocks.isNotEmpty) {
        setState(() {
          _phase = _PlanetPhase.theory;
          _narrativeBlockIndex = 0;
        });
        AnalyticsService.narrativeViewed(widget.planet.id, 'theory', 0);
      } else {
        _finishStartSequence();
      }
    }
  }

  // ─── Навигация по теории ───

  void _advanceTheory() {
    final blocks = _narrative!.theoryBlocks;
    if (_narrativeBlockIndex < blocks.length - 1) {
      setState(() {
        _narrativeBlockIndex++;
      });
      AnalyticsService.narrativeViewed(
          widget.planet.id, 'theory', _narrativeBlockIndex);
    } else {
      _finishStartSequence();
    }
  }

  // ─── Завершение стартовой последовательности ───

  Future<void> _finishStartSequence() async {
    await _storage.setNarrativeSeen(widget.planet.id);
    AnalyticsService.narrativeSequenceCompleted(widget.planet.id);
    setState(() {
      _phase = _PlanetPhase.taskList;
    });
  }

  // ─── Навигация по финальному нарративу ───

  void _advanceEndNarrative() {
    final blocks = _narrative!.endNarratives;
    if (_narrativeBlockIndex < blocks.length - 1) {
      setState(() {
        _narrativeBlockIndex++;
      });
      AnalyticsService.narrativeViewed(
          widget.planet.id, 'end', _narrativeBlockIndex);
    } else {
      // Закрываем bottom sheet
      Navigator.pop(context);
    }
  }

  // ─── Задания (логика без изменений) ───

  void _openTask(int index) {
    final task = widget.planet.tasks[index];
    AnalyticsService.taskStarted(widget.planet.id, task.id, task.number);

    for (var subTask in task.subTasks) {
      subTask.isAnswered = false;
      subTask.wasCorrect = null;
    }

    final hasSwipeSubtasks = task.subTasks.any((s) => s.type == TaskType.swipe);
    final firstSubTask = task.subTasks.first;

    setState(() {
      _phase = _PlanetPhase.taskActive;
      _currentTaskIndex = index;
      _currentSubTaskIndex = 0;
      _correctAnswersInTask = 0;
      _totalGradedInTask = 0;
      _currentTaskMistakes = [];
      _swipeAlertShownForCurrentTask = false;
      _showSwipeAlert = hasSwipeSubtasks && firstSubTask.type == TaskType.swipe;
      if (_showSwipeAlert) {
        _swipeAlertShownForCurrentTask = true;
      }
    });
  }

  void _closeTask() {
    setState(() {
      _phase = _PlanetPhase.taskList;
      _currentTaskIndex = null;
      _currentSubTaskIndex = 0;
      _showSwipeAlert = false;
      _swipeAlertShownForCurrentTask = false;
    });
  }

  void _closeAiTutor() {
    setState(() {
      _phase = _PlanetPhase.taskList;
      _aiTutorTaskIndex = null;
      _aiTutorMistakes = [];
    });
  }

  Future<void> _openAiTutor(int index) async {
    final task = widget.planet.tasks[index];
    final mistakes = await _storage.getTaskMistakes(task.id);
    if (!mounted) return;

    setState(() {
      _phase = _PlanetPhase.aiTutor;
      _aiTutorTaskIndex = index;
      _aiTutorMistakes = mistakes;
    });
  }

  void _dismissSwipeAlert() {
    setState(() {
      _showSwipeAlert = false;
    });
  }

  void _goToNextSubTask() {
    final task = widget.planet.tasks[_currentTaskIndex!];

    if (_currentSubTaskIndex < task.subTasks.length - 1) {
      final nextSubTask = task.subTasks[_currentSubTaskIndex + 1];
      setState(() {
        _currentSubTaskIndex++;
        if (!_swipeAlertShownForCurrentTask &&
            nextSubTask.type == TaskType.swipe) {
          _showSwipeAlert = true;
          _swipeAlertShownForCurrentTask = true;
        }
      });
    } else {
      task.calculateStars();
      _storage.saveTaskMistakes(task.id, _currentTaskMistakes);
      widget.planet.completedTasks =
          widget.planet.tasks.where((t) => t.isCompleted).length;
      widget.onTaskCompleted(task.id, task.stars);

      // Проверяем, все ли задания выполнены → показать финальный нарратив
      final allDone = widget.planet.tasks.every((t) => t.isCompleted);
      if (allDone &&
          _narrative != null &&
          _narrative!.endNarratives.isNotEmpty) {
        setState(() {
          _phase = _PlanetPhase.endNarrative;
          _narrativeBlockIndex = 0;
          _currentTaskIndex = null;
        });
        AnalyticsService.narrativeViewed(widget.planet.id, 'end', 0);
      } else {
        _closeTask();
      }
    }
  }



  void _registerMistake(
    SubTask subTask,
    String selectedAnswer,
    String correctAnswer,
  ) {
    if (_currentTaskIndex == null) return;

    final task = widget.planet.tasks[_currentTaskIndex!];
    final record = LearningMistake(
      planetId: widget.planet.id,
      planetName: widget.planet.name,
      taskId: task.id,
      taskTitle: task.title,
      taskNumber: task.number,
      subTaskIndex: _currentSubTaskIndex,
      taskType: subTask.type,
      question: subTask.question,
      selectedAnswer: selectedAnswer,
      correctAnswer: correctAnswer,
      baseExplanation: subTask.explanation,
    );

    final alreadyCaptured = _currentTaskMistakes.any(
      (mistake) =>
          mistake.subTaskIndex == record.subTaskIndex &&
          mistake.selectedAnswer == record.selectedAnswer &&
          mistake.correctAnswer == record.correctAnswer,
    );

    if (!alreadyCaptured) {
      _currentTaskMistakes.add(record);
    }
  }

  void _onSubTaskCorrect() {
    final task = widget.planet.tasks[_currentTaskIndex!];
    final subTask = task.subTasks[_currentSubTaskIndex];

    if (subTask.type != TaskType.theory) {
      subTask.isAnswered = true;
      subTask.wasCorrect = true;
      _correctAnswersInTask++;
      _totalGradedInTask++;
      AnalyticsService.subtaskAnswered(task.id, subTask.type.name, true);
    }

    _goToNextSubTask();
  }

  void _onSubTaskIncorrect() {
    final task = widget.planet.tasks[_currentTaskIndex!];
    final subTask = task.subTasks[_currentSubTaskIndex];

    if (subTask.type != TaskType.theory) {
      subTask.isAnswered = true;
      subTask.wasCorrect = false;
      _totalGradedInTask++;
      AnalyticsService.subtaskAnswered(task.id, subTask.type.name, false);
    }

    _goToNextSubTask();
  }

  // ─── Build ───

  @override
  Widget build(BuildContext context) {
    switch (_phase) {
      case _PlanetPhase.loading:
        return _buildLoading();
      case _PlanetPhase.startNarrative:
        return _buildStartNarrative();
      case _PlanetPhase.theory:
        return _buildTheoryPhase();
      case _PlanetPhase.taskList:
        return _buildTaskListSheet();
      case _PlanetPhase.taskActive:
        return _buildFullScreenTaskView();
      case _PlanetPhase.aiTutor:
        return _buildAiTutorScreen();
      case _PlanetPhase.endNarrative:
        return _buildEndNarrative();
    }
  }



  Widget _buildAiTutorScreen() {
    final taskIndex = _aiTutorTaskIndex;
    if (taskIndex == null) return _buildTaskListSheet();

    return AiTutorScreen(
      planet: widget.planet,
      task: widget.planet.tasks[taskIndex],
      mistakes: _aiTutorMistakes,
      onBack: _closeAiTutor,
    );
  }

  Widget _buildLoading() {
    return Container(
      decoration: const BoxDecoration(
        image: DecorationImage(
          image: AssetImage('assets/images/backgrounds/background.png'),
          fit: BoxFit.cover,
        ),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: const Center(
        child: CircularProgressIndicator(color: Colors.white),
      ),
    );
  }

  Widget _buildStartNarrative() {
    final block = _narrative!.startNarratives[_narrativeBlockIndex];
    return NarrativeBlockWidget(
      key: ValueKey('start_narr_$_narrativeBlockIndex'),
      narrativeBlock: block,
      onNext: _advanceStartNarrative,
    );
  }

  Widget _buildTheoryPhase() {
    final block = _narrative!.theoryBlocks[_narrativeBlockIndex];
    return NarrativeBlockWidget(
      key: ValueKey('theory_$_narrativeBlockIndex'),
      theoryBlock: block,
      onNext: _advanceTheory,
    );
  }

  Widget _buildEndNarrative() {
    final block = _narrative!.endNarratives[_narrativeBlockIndex];
    final isLast = _narrativeBlockIndex == _narrative!.endNarratives.length - 1;
    return NarrativeBlockWidget(
      key: ValueKey('end_narr_$_narrativeBlockIndex'),
      narrativeBlock: block,
      buttonText: isLast ? 'ЗАВЕРШИТЬ' : 'ДАЛЕЕ',
      onNext: _advanceEndNarrative,
    );
  }

  // ─── Список заданий (DraggableScrollableSheet) ───

  Widget _buildTaskListSheet() {
    return DraggableScrollableSheet(
      initialChildSize: 0.75,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (context, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xFFF5F0FA),
                Color(0xFFE8E0F0),
              ],
            ),
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: _buildTasksList(scrollController),
        );
      },
    );
  }

  Widget _buildTasksList(ScrollController scrollController) {
    return Column(
      children: [
        Container(
          margin: const EdgeInsets.only(top: 12),
          width: 40,
          height: 4,
          decoration: BoxDecoration(
            color: Colors.grey.withValues(alpha: 0.4),
            borderRadius: BorderRadius.circular(2),
          ),
        ),

        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.purple.withValues(alpha: 0.2),
                      blurRadius: 10,
                    ),
                  ],
                ),
                child: ClipOval(
                  child: Image.asset(
                    widget.planetImage,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.planet.name.toUpperCase(),
                      style: const TextStyle(
                        color: Color(0xFF4A3B6B),
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      widget.planet.description,
                      style: TextStyle(
                        color: const Color(0xFF4A3B6B).withValues(alpha: 0.7),
                        fontSize: 11,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () => Navigator.pop(context),
                icon: Image.asset(
                  'assets/images/ui/close_button.png',
                  width: 40,
                  height: 40,
                  color: const Color(0xFF522A70),
                  colorBlendMode: BlendMode.srcIn,
                ),
              ),
            ],
          ),
        ),

        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              ColorFiltered(
                colorFilter: const ColorFilter.mode(
                  Color(0xFF522A70),
                  BlendMode.srcIn,
                ),
                child: Image.asset(
                  'assets/images/ui/colored_star.png',
                  width: 24,
                  height: 24,
                ),
              ),
              const SizedBox(width: 4),
              Text(
                '${_getTotalStars()}',
                style: const TextStyle(
                  color: Color(0xFF4A3B6B),
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 8),

        Expanded(
          child: ListView.builder(
            controller: scrollController,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: widget.planet.tasks.length,
            itemBuilder: (context, index) {
              final task = widget.planet.tasks[index];
              final isLocked =
                  index > 0 && !widget.planet.tasks[index - 1].isCompleted;

              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: GestureDetector(
                  onTap: isLocked ? null : () => _openTask(index),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: isLocked
                          ? Colors.grey.withValues(alpha: 0.1)
                          : Colors.white.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: List.generate(3, (starIndex) {
                                final hasThisStar =
                                    task.isCompleted && starIndex < task.stars;
                                return Padding(
                                  padding: const EdgeInsets.only(right: 2),
                                  child: ColorFiltered(
                                    colorFilter: ColorFilter.mode(
                                      hasThisStar
                                          ? const Color(0xFF522A70)
                                          : isLocked
                                              ? Colors.grey
                                                  .withValues(alpha: 0.3)
                                              : Colors.grey
                                                  .withValues(alpha: 0.5),
                                      BlendMode.srcIn,
                                    ),
                                    child: Image.asset(
                                      hasThisStar
                                          ? 'assets/images/ui/colored_star.png'
                                          : 'assets/images/ui/uncollor_star.png',
                                      width: 24,
                                      height: 24,
                                    ),
                                  ),
                                );
                              }),
                            ),
                            const Spacer(),
                            Text(
                              '${task.number} ЗАДАНИЕ',
                              style: TextStyle(
                                color: isLocked
                                    ? Colors.grey.withValues(alpha: 0.5)
                                    : const Color(0xFF4A3B6B),
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(width: 8),
                            if (isLocked)
                              Icon(
                                Icons.lock,
                                color: Colors.grey.withValues(alpha: 0.4),
                                size: 20,
                              ),
                          ],
                        ),
                        if (task.isCompleted && !isLocked) ...[
                          const SizedBox(height: 10),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton.icon(
                              onPressed: () => _openAiTutor(index),
                              icon: const Icon(Icons.auto_awesome, size: 18),
                              label: const Text('ИИ-разбор'),
                              style: TextButton.styleFrom(
                                foregroundColor: const Color(0xFF522A70),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                textStyle: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),

        Padding(
          padding: const EdgeInsets.all(16),
          child: CustomButton(
            text: 'К ЗАДАНИЯМ !',
            onPressed: _findNextUncompletedTask,
            style: CustomButtonStyle.solid,
          ),
        ),
      ],
    );
  }

  int _getTotalStars() {
    return widget.planet.tasks.fold(0, (sum, task) => sum + task.stars);
  }

  void _findNextUncompletedTask() {
    final index = widget.planet.tasks.indexWhere((t) => !t.isCompleted);
    if (index != -1) {
      _openTask(index);
    }
  }

  // ─── Полноэкранный вид задания ───

  Widget _buildFullScreenTaskView() {
    final task = widget.planet.tasks[_currentTaskIndex!];
    final subTask = task.subTasks[_currentSubTaskIndex];
    final topPadding = MediaQuery.of(context).padding.top;

    // Показываем алерт перед свайпом
    if (_showSwipeAlert) {
      return _buildSwipeAlertScreen(task, topPadding);
    }

    // Теория
    if (subTask.type == TaskType.theory) {
      int previewStars = 0;
      if (_totalGradedInTask > 0) {
        final percentage = _correctAnswersInTask / _totalGradedInTask;
        if (percentage == 0) {
          previewStars = 0;
        } else if (percentage < 0.5) {
          previewStars = 1;
        } else if (percentage < 1.0) {
          previewStars = 2;
        } else {
          previewStars = 3;
        }
      } else {
        previewStars = 3;
      }

      return Container(
        decoration: const BoxDecoration(
          image: DecorationImage(
            image: AssetImage('assets/images/backgrounds/background.png'),
            fit: BoxFit.cover,
          ),
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Padding(
          padding: EdgeInsets.only(top: topPadding + 24),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: TheoryWidget(
              title: subTask.question,
              text: subTask.theoryText ?? '',
              stars: previewStars,
              isHappy: previewStars >= 2,
              onNext: _goToNextSubTask,
            ),
          ),
        ),
      );
    }

    // Обычные задания
    return Container(
      decoration: const BoxDecoration(
        image: DecorationImage(
          image: AssetImage('assets/images/backgrounds/background.png'),
          fit: BoxFit.cover,
        ),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Padding(
        padding: EdgeInsets.only(top: topPadding + 24),
        child: Column(
          children: [
            // Плашка с номером задания
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 40),
              padding:
                  const EdgeInsets.symmetric(horizontal: 40, vertical: 14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(30),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 10,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Text(
                task.title,
                style: const TextStyle(
                  color: Color(0xFF2D2D2D),
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),

            const SizedBox(height: 12),

            // Прогресс точки
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(task.subTasks.length - 1, (index) {
                final isCompleted = index < _currentSubTaskIndex;
                final isCurrent = index == _currentSubTaskIndex;
                return Container(
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: isCurrent ? 10 : 8,
                  height: isCurrent ? 10 : 8,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isCompleted
                        ? const Color(0xFF00BCD4)
                        : isCurrent
                            ? const Color(0xFF8B5CF6)
                            : Colors.white.withValues(alpha: 0.5),
                  ),
                );
              }),
            ),

            // Контент задания
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 20, vertical: 16),
                  child: subTask.type == TaskType.swipe
                      ? SwipeTaskWidget(
                          key: ValueKey(
                              'swipe_${_currentTaskIndex}_$_currentSubTaskIndex'),
                          question: subTask.question,
                          correctSwipeRight: subTask.correctSwipeRight!,
                          explanation: subTask.explanation,
                          leftLabel: subTask.swipeLeftLabel ?? 'ДОВЕРЯЮ',
                          rightLabel:
                              subTask.swipeRightLabel ?? 'НЕ ДОВЕРЯЮ',
                          imagePath: subTask.imagePath,
                          onCorrect: _onSubTaskCorrect,
                          onIncorrect: _onSubTaskIncorrect,
                          onMistake: (selected, correct) =>
                              _registerMistake(subTask, selected, correct),
                        )
                      : subTask.type == TaskType.fillInBlank
                          ? FillInBlankTaskWidget(
                              key: ValueKey(
                                  'fillin_${_currentTaskIndex}_$_currentSubTaskIndex'),
                              question: subTask.question,
                              textWithBlank: subTask.textWithBlank!,
                              blanks: subTask.blanks!,
                              explanation: subTask.explanation,
                              onCorrect: _onSubTaskCorrect,
                              onIncorrect: _onSubTaskIncorrect,
                              onMistake: (selected, correct) =>
                                  _registerMistake(subTask, selected, correct),
                            )
                          : MultiChoiceTaskWidget(
                              key: ValueKey(
                                  'choice_${_currentTaskIndex}_$_currentSubTaskIndex'),
                              question: subTask.question,
                              options: subTask.options!,
                              correctIndex: subTask.correctOptionIndex!,
                              explanation: subTask.explanation,
                              imagePath: subTask.imagePath,
                              optionImages: subTask.optionImages,
                              onCorrect: _onSubTaskCorrect,
                              onIncorrect: _onSubTaskIncorrect,
                              onMistake: (selected, correct) =>
                                  _registerMistake(subTask, selected, correct),
                            ),
                ),
              ),
            ),

            // Кнопка назад
            Padding(
              padding: EdgeInsets.fromLTRB(
                  16, 8, 16, MediaQuery.of(context).padding.bottom + 16),
              child: Row(
                children: [
                  TextButton.icon(
                    onPressed: _closeTask,
                    icon:
                        const Icon(Icons.arrow_back, color: Colors.white),
                    label: const Text(
                      'К списку',
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Экран алерта перед свайп-заданием
  Widget _buildSwipeAlertScreen(Task task, double topPadding) {
    return Container(
      decoration: const BoxDecoration(
        image: DecorationImage(
          image: AssetImage('assets/images/backgrounds/background.png'),
          fit: BoxFit.cover,
        ),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Padding(
        padding: EdgeInsets.only(top: topPadding + 24),
        child: Column(
          children: [
            // Плашка с номером задания
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 40),
              padding:
                  const EdgeInsets.symmetric(horizontal: 40, vertical: 14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(30),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 10,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Text(
                task.title,
                style: const TextStyle(
                  color: Color(0xFF2D2D2D),
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),

            // Контент алерта
            Expanded(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(24),
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Color(0xFF00BCD4),
                          Color(0xFF8B5CF6),
                          Color(0xFFFF6B9D),
                        ],
                      ),
                    ),
                    child: Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: const Color(0xFF6B4E9B),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Builder(
                        builder: (context) {
                          final firstSwipe = task.subTasks
                              .where((s) => s.type == TaskType.swipe)
                              .firstOrNull;
                          final leftLabel =
                              firstSwipe?.swipeLeftLabel ?? 'доверяю';
                          final rightLabel =
                              firstSwipe?.swipeRightLabel ?? 'не доверяю';

                          return Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text(
                                'Для выполнения задания\nнеобходимо свайпнуть',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  height: 1.3,
                                ),
                              ),
                              const SizedBox(height: 8),
                              RichText(
                                textAlign: TextAlign.center,
                                text: TextSpan(
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    height: 1.5,
                                                              ),
                                  children: [
                                    const TextSpan(
                                      text: 'ВПРАВО',
                                      style: TextStyle(
                                          color: Color(0xFFFF4D4D)),
                                    ),
                                    TextSpan(
                                      text: ' – $rightLabel\n',
                                      style: const TextStyle(
                                          color: Colors.white),
                                    ),
                                    const TextSpan(
                                      text: 'ВЛЕВО',
                                      style: TextStyle(
                                          color: Color(0xFF00E5CC)),
                                    ),
                                    TextSpan(
                                      text: ' – $leftLabel',
                                      style: const TextStyle(
                                          color: Colors.white),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 24),
                              Image.asset(
                                'assets/images/ui/swipe_alert.png',
                                height: 200,
                                fit: BoxFit.contain,
                                errorBuilder:
                                    (context, error, stackTrace) {
                                  return Container(
                                    height: 200,
                                    width: 200,
                                    decoration: BoxDecoration(
                                      color: Colors.white
                                          .withValues(alpha: 0.1),
                                      borderRadius:
                                          BorderRadius.circular(16),
                                    ),
                                    child: const Icon(
                                      Icons.swipe,
                                      size: 80,
                                      color: Colors.white54,
                                    ),
                                  );
                                },
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // Кнопка "К ЗАДАНИЮ"
            Padding(
              padding: EdgeInsets.fromLTRB(24, 16, 24,
                  MediaQuery.of(context).padding.bottom + 24),
              child: CustomButton(
                text: 'К ЗАДАНИЮ',
                onPressed: _dismissSwipeAlert,
                style: CustomButtonStyle.solid,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
