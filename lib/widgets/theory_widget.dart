import 'package:flutter/material.dart';
import 'custom_button.dart';
import '../services/audio_service.dart';

class TheoryWidget extends StatefulWidget {
  final String title;
  final String text;
  final int stars;
  final bool isHappy;
  final VoidCallback onNext;

  const TheoryWidget({
    super.key,
    required this.title,
    required this.text,
    required this.stars,
    required this.isHappy,
    required this.onNext,
  });

  @override
  State<TheoryWidget> createState() => _TheoryWidgetState();
}

class _TheoryWidgetState extends State<TheoryWidget> {
  final AudioService _audio = AudioService();

  @override
  void initState() {
    super.initState();
    // Воспроизводим звук level_done при 3 звёздах
    if (widget.stars == 3) {
      _audio.playLevelDone();
    }
  }

  // Картинка инопланетянина зависит от количества звёзд
  String get _characterImage {
    switch (widget.stars) {
      case 0:
        return 'assets/images/characters/alien_unhappy.png';
      case 1:
        return 'assets/images/characters/alien_unhappy.png';
      case 2:
        return 'assets/images/characters/alien_points_finger.png';
      case 3:
        return 'assets/images/characters/alien_happy.png';
      default:
        return 'assets/images/characters/alien_neutral.png';
    }
  }

  String get _resultMessage {
    switch (widget.stars) {
      case 0:
        return 'ПОПРОБУЙ ЕЩЕ РАЗ !';
      case 1:
        return 'НЕ СДАВАЙСЯ !';
      case 2:
        return 'ПОДНАЖМИ !';
      case 3:
        return 'ОТЛИЧНО !';
      default:
        return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Заголовок с иконкой домика
        Container(
          margin: const EdgeInsets.only(top: 8),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(30),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.home,
                color: Color(0xFF8B5CF6),
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                widget.title,
                style: const TextStyle(
                  color: Color(0xFF2D2D2D),
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),

        // Прогресс
        Padding(
          padding: const EdgeInsets.fromLTRB(0, 20, 0, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'ПРОГРЕСС',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: 1.0,
                  backgroundColor: Colors.white.withValues(alpha: 0.2),
                  valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF00BCD4)),
                  minHeight: 6,
                ),
              ),
            ],
          ),
        ),

        // Текст объяснения
        Container(
          margin: const EdgeInsets.symmetric(vertical: 20),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            widget.text,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              height: 1.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),

        // Инопланетянин — картинка зависит от количества звёзд
        SizedBox(
          height: 180,
          child: Image.asset(
            _characterImage,
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) {
              // Fallback если картинки нет
              return Icon(
                widget.isHappy ? Icons.sentiment_very_satisfied : Icons.sentiment_dissatisfied,
                size: 100,
                color: Colors.white.withValues(alpha: 0.5),
              );
            },
          ),
        ),

        // Сообщение результата
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(
            _resultMessage,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),

        // Звёзды
        Padding(
          padding: const EdgeInsets.only(bottom: 20),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(3, (index) {
              final isFilled = index < widget.stars;
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: ColorFiltered(
                  colorFilter: ColorFilter.mode(
                    isFilled
                        ? const Color(0xFFF9E9DD)
                        : Colors.white.withValues(alpha: 0.5),
                    BlendMode.srcIn,
                  ),
                  child: Image.asset(
                    isFilled
                        ? 'assets/images/ui/colored_star.png'
                        : 'assets/images/ui/uncollor_star.png',
                    width: 48,
                    height: 48,
                  ),
                ),
              );
            }),
          ),
        ),

        // Кнопка
        CustomButton(
          text: 'Следующее задание',
          onPressed: widget.onNext,
          style: CustomButtonStyle.solid,
        ),
      ],
    );
  }
}
