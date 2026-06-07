import 'package:flutter/material.dart';

class IntroPage extends StatelessWidget {
  final String text;
  final String characterImage;
  final bool showUFO;

  const IntroPage({
    super.key,
    required this.text,
    required this.characterImage,
    this.showUFO = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        image: DecorationImage(
          image: AssetImage('assets/images/backgrounds/background.png'),
          fit: BoxFit.cover,
        ),
      ),
      child: Stack(
        children: [
          // Персонаж на весь экран (под текстом)
          Positioned.fill(
            child: Image.asset(
              characterImage,
              fit: BoxFit.fitWidth, // По ширине, сохраняя пропорции
              alignment: Alignment.bottomCenter, // Выравниваем по низу
            ),
          ),

          // Текст сверху поверх картинки
          Positioned(
            top: MediaQuery.of(context).padding.top + 16,
            left: 24,
            right: 24,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                text,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  height: 1.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
