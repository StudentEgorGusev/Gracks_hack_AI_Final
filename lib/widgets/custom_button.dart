import 'package:flutter/material.dart';
import '../services/audio_service.dart';

enum CustomButtonStyle {
  transparent, // Для главного экрана и интро (полупрозрачная с свечением)
  solid,       // Для заданий (непрозрачная фиолетовая)
  cyan,        // Бирюзовая кнопка (Следующее задание, К заданиям)
}

class CustomButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final CustomButtonStyle style;
  final bool isEnabled;

  const CustomButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.style = CustomButtonStyle.transparent,
    this.isEnabled = true,
  });

  void _handleTap() {
    if (onPressed != null && isEnabled) {
      AudioService().playButton();
      onPressed!();
    }
  }

  @override
  Widget build(BuildContext context) {
    switch (style) {
      case CustomButtonStyle.transparent:
        return _buildTransparentButton();
      case CustomButtonStyle.solid:
        return _buildSolidButton();
      case CustomButtonStyle.cyan:
        return _buildCyanButton();
    }
  }

  // Прозрачная кнопка для главного экрана и интро
  Widget _buildTransparentButton() {
    return Container(
      width: double.infinity,
      height: 60,
      decoration: BoxDecoration(
        // Градиентная обводка через внешний контейнер
        borderRadius: BorderRadius.circular(30),
        gradient: const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            Color(0xFFFF6B9D), // Розовый слева
            Color(0xFF00BCD4), // Бирюзовый справа
          ],
        ),
        boxShadow: [
          // Свечение по периметру
          BoxShadow(
            color: const Color(0xFFFF6B9D).withValues(alpha: 0.4),
            blurRadius: 20,
            spreadRadius: 1,
            offset: const Offset(-5, 0),
          ),
          BoxShadow(
            color: const Color(0xFF00BCD4).withValues(alpha: 0.4),
            blurRadius: 20,
            spreadRadius: 1,
            offset: const Offset(5, 0),
          ),
          BoxShadow(
            color: const Color(0xFF8B5CF6).withValues(alpha: 0.3),
            blurRadius: 15,
            spreadRadius: 0,
          ),
        ],
      ),
      child: Container(
        margin: const EdgeInsets.all(3), // Толщина обводки
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(27),
          // Полупрозрачный фиолетовый фон
          color: const Color(0xFF4A3B6B).withValues(alpha: 0.7),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: _handleTap,
            borderRadius: BorderRadius.circular(27),
            child: Center(
              child: Text(
                text.toUpperCase(),
                style: const TextStyle(
                  color: Color(0xFFFFB4D0), // Розоватый текст
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.5,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // Непрозрачная фиолетовая кнопка для заданий
  Widget _buildSolidButton() {
    final bool enabled = isEnabled && onPressed != null;

    return Container(
      width: double.infinity,
      height: 60,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        // Градиентная обводка
        gradient: enabled
            ? const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            Color(0xFFFF6B9D),
            Color(0xFF00BCD4),
          ],
        )
            : null,
        color: enabled ? null : Colors.grey[300],
        boxShadow: enabled
            ? [
          BoxShadow(
            color: const Color(0xFFFF6B9D).withValues(alpha: 0.3),
            blurRadius: 15,
            offset: const Offset(-3, 0),
          ),
          BoxShadow(
            color: const Color(0xFF00BCD4).withValues(alpha: 0.3),
            blurRadius: 15,
            offset: const Offset(3, 0),
          ),
        ]
            : null,
      ),
      child: Container(
        margin: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(27),
          color: enabled
              ? const Color(0xFF5B3D8A) // Непрозрачный фиолетовый
              : Colors.grey[300],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: enabled ? _handleTap : null,
            borderRadius: BorderRadius.circular(27),
            child: Center(
              child: Text(
                text.toUpperCase(),
                style: TextStyle(
                  color: enabled ? const Color(0xFFFFD54F) : Colors.grey[500], // Жёлтый текст
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.5,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // Бирюзовая кнопка
  Widget _buildCyanButton() {
    return Container(
      width: double.infinity,
      height: 60,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        gradient: const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            Color(0xFFFF6B9D),
            Color(0xFF00BCD4),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF00BCD4).withValues(alpha: 0.4),
            blurRadius: 20,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Container(
        margin: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(27),
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF00D4E0),
              Color(0xFF00A0B0),
            ],
          ),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: _handleTap,
            borderRadius: BorderRadius.circular(27),
            child: Center(
              child: Text(
                text,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
