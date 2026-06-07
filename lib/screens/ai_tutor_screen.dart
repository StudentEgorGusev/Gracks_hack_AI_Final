import 'package:flutter/material.dart';

import '../models/ai_tutor_response.dart';
import '../models/learning_mistake.dart';
import '../models/planet_model.dart';
import '../models/task_model.dart';
import '../services/ai_tutor_service.dart';
import '../widgets/custom_button.dart';

class AiTutorScreen extends StatefulWidget {
  final Planet planet;
  final Task task;
  final List<LearningMistake> mistakes;
  final VoidCallback onBack;

  const AiTutorScreen({
    super.key,
    required this.planet,
    required this.task,
    required this.mistakes,
    required this.onBack,
  });

  @override
  State<AiTutorScreen> createState() => _AiTutorScreenState();
}

class _AiTutorScreenState extends State<AiTutorScreen> {
  final AiTutorService _service = AiTutorService();

  bool _isLoading = true;
  String? _error;
  AiTutorResponse? _response;

  @override
  void initState() {
    super.initState();
    _loadExplanation();
  }

  Future<void> _loadExplanation() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final response = await _service.explainTask(
        planet: widget.planet,
        task: widget.task,
        mistakes: widget.mistakes,
      );
      if (!mounted) return;
      setState(() {
        _response = response;
        _isLoading = false;
      });
    } on AiTutorException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Grax не смог подготовить разбор. Попробуй ещё раз.';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;

    return Container(
      decoration: const BoxDecoration(
        image: DecorationImage(
          image: AssetImage('assets/images/backgrounds/background.png'),
          fit: BoxFit.cover,
        ),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Padding(
        padding: EdgeInsets.only(top: topPadding + 16),
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                child: _isLoading
                    ? _buildLoading()
                    : _error != null
                        ? _buildError(_error!)
                        : _buildExplanation(_response!),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          IconButton(
            onPressed: widget.onBack,
            icon: const Icon(Icons.arrow_back, color: Colors.white),
          ),
          const Expanded(
            child: Text(
              'ИИ-РАЗБОР ОШИБОК',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 48),
        ],
      ),
    );
  }

  Widget _buildLoading() {
    return Center(
      key: const ValueKey('ai_loading'),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset(
            'assets/images/characters/alien_points_finger.png',
            height: 140,
            errorBuilder: (context, error, stackTrace) => const Icon(
              Icons.psychology,
              color: Colors.white,
              size: 96,
            ),
          ),
          const SizedBox(height: 16),
          const CircularProgressIndicator(color: Colors.white),
          const SizedBox(height: 16),
          const Text(
            'Grax изучает твои ответы...',
            style: TextStyle(color: Colors.white, fontSize: 16),
          ),
        ],
      ),
    );
  }

  Widget _buildError(String message) {
    return SingleChildScrollView(
      key: const ValueKey('ai_error'),
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          _glassCard(
            child: Column(
              children: [
                const Icon(Icons.wifi_off, color: Colors.orange, size: 48),
                const SizedBox(height: 12),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          CustomButton(
            text: 'ПОПРОБОВАТЬ ЕЩЁ',
            onPressed: _loadExplanation,
            style: CustomButtonStyle.solid,
          ),
        ],
      ),
    );
  }

  Widget _buildExplanation(AiTutorResponse response) {
    return SingleChildScrollView(
      key: const ValueKey('ai_response'),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _glassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  response.title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  response.summary,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Ошибок в разборе: ${widget.mistakes.length}',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.72),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          ...response.theoryBlocks.map(
            (block) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _sectionCard(
                icon: Icons.auto_stories,
                title: 'Объяснение',
                text: block,
              ),
            ),
          ),
          _tipsCard(response.practiceTips),
          const SizedBox(height: 12),
          _quizCard(response.miniQuiz),
          const SizedBox(height: 12),
          Center(
            child: Text(
              'Модель: ${response.model} • ${response.latencyMs} мс',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.55),
                fontSize: 11,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _tipsCard(List<String> tips) {
    return _glassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.rocket_launch, color: Color(0xFF00BCD4), size: 22),
              SizedBox(width: 8),
              Text(
                'Как отвечать в следующий раз',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ...tips.map(
            (tip) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('• ', style: TextStyle(color: Colors.white, fontSize: 16)),
                  Expanded(
                    child: Text(
                      tip,
                      style: const TextStyle(color: Colors.white, fontSize: 15, height: 1.35),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _quizCard(AiTutorMiniQuiz quiz) {
    return _glassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.quiz, color: Color(0xFFFFD54F), size: 22),
              SizedBox(width: 8),
              Text(
                'Мини-вопрос',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            quiz.question,
            style: const TextStyle(color: Colors.white, fontSize: 15, height: 1.35),
          ),
          const SizedBox(height: 10),
          ...quiz.options.map((option) {
            final isCorrect = option == quiz.correctAnswer;
            return Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: isCorrect
                    ? Colors.green.withValues(alpha: 0.22)
                    : Colors.white.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isCorrect
                      ? Colors.greenAccent.withValues(alpha: 0.7)
                      : Colors.white.withValues(alpha: 0.12),
                ),
              ),
              child: Text(
                option,
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: isCorrect ? FontWeight.bold : FontWeight.w500,
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _sectionCard({
    required IconData icon,
    required String title,
    required String text,
  }) {
    return _glassCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: const Color(0xFFFF6B9D), size: 24),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  text,
                  style: const TextStyle(color: Colors.white, fontSize: 15, height: 1.4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _glassCard({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
      ),
      child: child,
    );
  }
}
