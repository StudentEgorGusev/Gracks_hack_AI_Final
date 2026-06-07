import 'package:flutter/material.dart';
import '../services/audio_service.dart';

class SwipeTaskWidget extends StatefulWidget {
  final String question;
  final bool correctSwipeRight;
  final String? explanation;
  final VoidCallback onCorrect;
  final VoidCallback onIncorrect;
  final void Function(String selectedAnswer, String correctAnswer)? onMistake;
  final String leftLabel;
  final String rightLabel;
  final String? imagePath;

  const SwipeTaskWidget({
    super.key,
    required this.question,
    required this.correctSwipeRight,
    this.explanation,
    required this.onCorrect,
    required this.onIncorrect,
    this.onMistake,
    this.leftLabel = 'ДОВЕРЯЮ',
    this.rightLabel = 'НЕ ДОВЕРЯЮ',
    this.imagePath,
  });

  @override
  State<SwipeTaskWidget> createState() => _SwipeTaskWidgetState();
}

class _SwipeTaskWidgetState extends State<SwipeTaskWidget>
    with SingleTickerProviderStateMixin {
  final AudioService _audio = AudioService();
  double _dragOffset = 0;
  late AnimationController _controller;
  late Animation<double> _animation;
  bool _hasAnswered = false;
  bool? _wasCorrect;
  bool _showResult = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _animation = Tween<double>(begin: 0, end: 0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );
    _controller.addListener(() {
      setState(() {
        _dragOffset = _animation.value;
      });
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onPanUpdate(DragUpdateDetails details) {
    if (_hasAnswered) return;
    setState(() {
      _dragOffset += details.delta.dx;
    });
  }

  void _onPanEnd(DragEndDetails details) {
    if (_hasAnswered) return;

    final threshold = MediaQuery.of(context).size.width * 0.25;

    if (_dragOffset.abs() > threshold) {
      _hasAnswered = true;
      final swipedRight = _dragOffset > 0;
      final isCorrect = swipedRight == widget.correctSwipeRight;

      setState(() {
        _wasCorrect = isCorrect;
        _showResult = true;
      });

      // Воспроизводим звук правильного/неправильного ответа
      if (isCorrect) {
        _audio.playCorrectAnswer();
      } else {
        _audio.playWrongAnswer();
        final selectedAnswer = swipedRight ? widget.rightLabel : widget.leftLabel;
        final correctAnswer = widget.correctSwipeRight ? widget.rightLabel : widget.leftLabel;
        widget.onMistake?.call(selectedAnswer, correctAnswer);
      }

      final targetOffset = swipedRight
          ? MediaQuery.of(context).size.width
          : -MediaQuery.of(context).size.width;

      _animation = Tween<double>(begin: _dragOffset, end: targetOffset).animate(
        CurvedAnimation(parent: _controller, curve: Curves.easeOut),
      );
      _controller.forward(from: 0);
    } else {
      _animation = Tween<double>(begin: _dragOffset, end: 0).animate(
        CurvedAnimation(parent: _controller, curve: Curves.easeOut),
      );
      _controller.forward(from: 0);
    }
  }

  void _onNextPressed() {
    if (_wasCorrect == true) {
      widget.onCorrect();
    } else {
      widget.onIncorrect();
    }
  }

  void _onRetryPressed() {
    setState(() {
      _hasAnswered = false;
      _wasCorrect = null;
      _showResult = false;
      _dragOffset = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final progress = (_dragOffset / screenWidth).clamp(-1.0, 1.0);

    // Показываем результат ИЛИ карточку - но на том же месте
    return Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        // Карточка для свайпа ИЛИ результат
        if (!_showResult)
          _buildSwipeCard(screenWidth, progress)
        else
          _buildResultCard(screenWidth),

        const SizedBox(height: 20),

        // Индикаторы направления ИЛИ кнопки
        if (!_showResult)
          _buildDirectionIndicators(progress)
        else
          _buildActionButtons(),
      ],
    );
  }

  Widget _buildSwipeCard(double screenWidth, double progress) {
    return GestureDetector(
      onPanUpdate: _onPanUpdate,
      onPanEnd: _onPanEnd,
      child: Transform.translate(
        offset: Offset(_dragOffset, 0),
        child: Transform.rotate(
          angle: progress * 0.08,
          child: Container(
            width: screenWidth * 0.85,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.15),
                  blurRadius: 15,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Картинка задания (если есть)
                if (widget.imagePath != null) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.asset(
                      widget.imagePath!,
                      width: double.infinity,
                      height: 200,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => const SizedBox.shrink(),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                Text(
                  widget.question,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Color(0xFF2D2D2D),
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildResultCard(double screenWidth) {
    return Container(
      width: screenWidth * 0.85,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: _wasCorrect == true
            ? Colors.green.withValues(alpha: 0.15)
            : Colors.red.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: _wasCorrect == true ? Colors.green : Colors.red,
          width: 2,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            _wasCorrect == true ? Icons.check_circle : Icons.cancel,
            color: _wasCorrect == true ? Colors.green : Colors.red,
            size: 56,
          ),
          const SizedBox(height: 12),
          Text(
            _wasCorrect == true ? 'Правильно!' : 'Неправильно',
            style: TextStyle(
              color: _wasCorrect == true ? Colors.green : Colors.red,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          if (_wasCorrect == false && widget.explanation != null) ...[
            const SizedBox(height: 12),
            Text(
              widget.explanation!,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 14,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDirectionIndicators(double progress) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Влево
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.start,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const Icon(
                  Icons.arrow_back,
                  color: Colors.white,
                  size: 28,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    widget.leftLabel,
                    softWrap: true,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          // Вправо
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Text(
                    widget.rightLabel,
                    textAlign: TextAlign.right,
                    softWrap: true,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(
                  Icons.arrow_forward,
                  color: Colors.white,
                  size: 28,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons() {
    if (_wasCorrect == false) {
      return Row(
        children: [
          Expanded(
            child: Container(
              height: 50,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(25),
                border: Border.all(color: Colors.white, width: 2),
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: _onRetryPressed,
                  borderRadius: BorderRadius.circular(25),
                  child: const Center(
                    child: Text(
                      'Ещё раз',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Container(
              height: 50,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(25),
                gradient: const LinearGradient(
                  colors: [Color(0xFFFF6B9D), Color(0xFF00BCD4)],
                ),
              ),
              child: Container(
                margin: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(23),
                  color: const Color(0xFF5B3D8A),
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: _onNextPressed,
                    borderRadius: BorderRadius.circular(23),
                    child: const Center(
                      child: Text(
                        'Далее',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    }

    return Container(
      width: double.infinity,
      height: 56,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          colors: [Color(0xFFFF6B9D), Color(0xFF00BCD4)],
        ),
      ),
      child: Container(
        margin: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(25),
          color: const Color(0xFF5B3D8A),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: _onNextPressed,
            borderRadius: BorderRadius.circular(25),
            child: const Center(
              child: Text(
                'Следующее задание',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
