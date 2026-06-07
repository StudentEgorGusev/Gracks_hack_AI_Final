import 'package:flutter/material.dart';
import '../models/narrative_model.dart';
import 'custom_button.dart';

/// Полноэкранный виджет для отображения одного блока нарратива или теории.
///
/// Для нарратива: показывает картинку персонажа и текст реплики.
/// Для теории: показывает заголовок, текст с выделенными словами.
class NarrativeBlockWidget extends StatelessWidget {
  final NarrativeBlock? narrativeBlock;
  final TheoryBlock? theoryBlock;
  final VoidCallback onNext;
  final String buttonText;

  const NarrativeBlockWidget({
    super.key,
    this.narrativeBlock,
    this.theoryBlock,
    required this.onNext,
    this.buttonText = 'ДАЛЕЕ',
  }) : assert(narrativeBlock != null || theoryBlock != null);

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;
    final bottomPadding = MediaQuery.of(context).padding.bottom;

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
            // Заголовок-пилюля (только для теории)
            if (theoryBlock != null)
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 40),
                padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 14),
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
                  theoryBlock!.title.toUpperCase(),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Color(0xFF2D2D2D),
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),

            if (theoryBlock != null) const SizedBox(height: 16),

            // Карточка с контентом
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: _buildCard(),
                ),
              ),
            ),

            // Кнопка «ДАЛЕЕ»
            Padding(
              padding: EdgeInsets.fromLTRB(24, 16, 24, bottomPadding + 24),
              child: CustomButton(
                text: buttonText,
                onPressed: onNext,
                style: CustomButtonStyle.solid,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCard() {
    return Container(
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
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: const Color(0xFF6B4E9B),
          borderRadius: BorderRadius.circular(20),
        ),
        child: narrativeBlock != null
            ? _buildNarrativeContent()
            : _buildTheoryContent(),
      ),
    );
  }

  Widget _buildNarrativeContent() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Картинка персонажа
        Image.asset(
          narrativeBlock!.characterImage,
          height: 350,
          fit: BoxFit.contain,
          errorBuilder: (context, error, stackTrace) {
            return Container(
              height: 280,
              width: 280,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(
                Icons.person,
                size: 80,
                color: Colors.white54,
              ),
            );
          },
        ),
        const SizedBox(height: 16),
        // Текст реплики
        Text(
          narrativeBlock!.text,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w600,
            height: 1.4,
          ),
        ),
      ],
    );
  }

  Widget _buildTheoryContent() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Текст теории с выделенными словами
        _buildHighlightedText(
          theoryBlock!.text,
          theoryBlock!.highlightedWords,
        ),
      ],
    );
  }

  /// Строит RichText с выделенными словами зелёным цветом.
  Widget _buildHighlightedText(String text, List<String> highlights) {
    if (highlights.isEmpty) {
      return Text(
        text,
        textAlign: TextAlign.left,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 16,
          height: 1.5,
        ),
      );
    }

    // Строим паттерн для поиска выделяемых слов
    final pattern = highlights
        .map((w) => RegExp.escape(w))
        .join('|');
    final regex = RegExp(pattern, caseSensitive: false);

    final spans = <TextSpan>[];
    int lastEnd = 0;

    for (final match in regex.allMatches(text)) {
      // Текст до совпадения
      if (match.start > lastEnd) {
        spans.add(TextSpan(text: text.substring(lastEnd, match.start)));
      }
      // Выделенное слово
      spans.add(TextSpan(
        text: match.group(0),
        style: const TextStyle(
          color: Color(0xFF00FF88),
          fontWeight: FontWeight.bold,
        ),
      ));
      lastEnd = match.end;
    }

    // Оставшийся текст
    if (lastEnd < text.length) {
      spans.add(TextSpan(text: text.substring(lastEnd)));
    }

    return RichText(
      textAlign: TextAlign.left,
      text: TextSpan(
        style: const TextStyle(
          color: Colors.white,
          fontSize: 16,
          height: 1.5,
          ),
        children: spans,
      ),
    );
  }
}
