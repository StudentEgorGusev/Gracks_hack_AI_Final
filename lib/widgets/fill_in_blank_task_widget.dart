import 'package:flutter/material.dart';
import '../models/task_model.dart';
import '../services/audio_service.dart';
import 'answer_option_button.dart';

class FillInBlankTaskWidget extends StatefulWidget {
  final String question;
  final String textWithBlank;
  final List<BlankOption> blanks;
  final String? explanation;
  final VoidCallback onCorrect;
  final VoidCallback onIncorrect;
  final void Function(String selectedAnswer, String correctAnswer)? onMistake;

  const FillInBlankTaskWidget({
    super.key,
    required this.question,
    required this.textWithBlank,
    required this.blanks,
    this.explanation,
    required this.onCorrect,
    required this.onIncorrect,
    this.onMistake,
  });

  @override
  State<FillInBlankTaskWidget> createState() => _FillInBlankTaskWidgetState();
}

class _FillInBlankTaskWidgetState extends State<FillInBlankTaskWidget> {
  final AudioService _audio = AudioService();

  /// Индекс текущего пропуска, который заполняет пользователь (0, 1, ...)
  int _currentBlankIndex = 0;

  /// Выбранные ответы для каждого пропуска (null = ещё не выбран)
  late List<int?> _selectedAnswers;

  /// Выбранный вариант для текущего пропуска (до нажатия "Проверить").
  /// В ValueNotifier — чтобы при тапе по варианту перерисовывались
  /// ТОЛЬКО варианты, без всего остального дерева.
  final ValueNotifier<int?> _currentSelection = ValueNotifier<int?>(null);

  bool _isChecked = false;
  bool? _isAllCorrect;

  /// Результат проверки каждого пропуска
  late List<bool?> _blankResults;

  @override
  void initState() {
    super.initState();
    _selectedAnswers = List.filled(widget.blanks.length, null);
    _blankResults = List.filled(widget.blanks.length, null);
  }

  @override
  void dispose() {
    _currentSelection.dispose();
    super.dispose();
  }

  void _selectOption(int index) {
    if (_isChecked) return;
    // Без setState — обновляется только ValueNotifier.
    _currentSelection.value = index;
  }

  void _confirmCurrentBlank() {
    final selection = _currentSelection.value;
    if (selection == null) return;
    final hasNextBlank = _currentBlankIndex < widget.blanks.length - 1;

    setState(() {
      _selectedAnswers[_currentBlankIndex] = selection;

      if (hasNextBlank) {
        // Переходим к следующему пропуску
        _currentBlankIndex++;
      }
      // Если последний — не переходим, ждём "ПРОВЕРИТЬ"
    });

    if (hasNextBlank) {
      _currentSelection.value = null;
    }
  }

  bool get _allBlanksFilled {
    return _selectedAnswers.every((a) => a != null);
  }

  void _checkAnswer() {
    if (!_allBlanksFilled) return;

    bool allCorrect = true;
    for (int i = 0; i < widget.blanks.length; i++) {
      final correct = _selectedAnswers[i] == widget.blanks[i].correctIndex;
      _blankResults[i] = correct;
      if (!correct) allCorrect = false;
    }

    setState(() {
      _isChecked = true;
      _isAllCorrect = allCorrect;
    });

    if (allCorrect) {
      _audio.playCorrectAnswer();
    } else {
      _audio.playWrongAnswer();
      final selected = <String>[];
      final correct = <String>[];
      for (int i = 0; i < widget.blanks.length; i++) {
        if (_blankResults[i] == false) {
          final selectedIndex = _selectedAnswers[i];
          if (selectedIndex != null) {
            selected.add('Пропуск ${i + 1}: ${widget.blanks[i].options[selectedIndex]}');
          }
          correct.add('Пропуск ${i + 1}: ${widget.blanks[i].options[widget.blanks[i].correctIndex]}');
        }
      }
      widget.onMistake?.call(selected.join('; '), correct.join('; '));
    }
  }

  void _onNextPressed() {
    if (_isAllCorrect == true) {
      widget.onCorrect();
    } else {
      widget.onIncorrect();
    }
  }

  void _onRetryPressed() {
    _currentSelection.value = null;
    setState(() {
      _currentBlankIndex = 0;
      _selectedAnswers = List.filled(widget.blanks.length, null);
      _blankResults = List.filled(widget.blanks.length, null);
      _isChecked = false;
      _isAllCorrect = null;
    });
  }

  /// Строит текст с пропусками.
  /// Каждый ___ заменяется на выбранное слово или подчёркивание.
  Widget _buildTextWithBlanks() {
    final text = widget.textWithBlank;
    final parts = text.split('___');

    final List<InlineSpan> spans = [];

    for (int i = 0; i < parts.length; i++) {
      spans.add(TextSpan(text: parts[i]));

      // После каждой части (кроме последней) вставляем пропуск
      if (i < parts.length - 1 && i < widget.blanks.length) {
        final answer = _selectedAnswers[i];

        if (answer != null) {
          final word = widget.blanks[i].options[answer];
          Color wordColor;
          if (_isChecked) {
            wordColor = _blankResults[i] == true ? Colors.green : Colors.red;
          } else if (i == _currentBlankIndex) {
            wordColor = const Color(0xFF8B5CF6);
          } else {
            wordColor = const Color(0xFF00BCD4);
          }

          spans.add(
            TextSpan(
              text: word,
              style: TextStyle(
                color: wordColor,
                fontWeight: FontWeight.w800,
                decoration: TextDecoration.underline,
                decorationColor: wordColor,
              ),
            ),
          );
        } else {
          // Пустой пропуск
          final bool isActive = i == _currentBlankIndex && !_isChecked;
          spans.add(
            TextSpan(
              text: '______',
              style: TextStyle(
                color: isActive ? const Color(0xFF8B5CF6) : Colors.grey,
                fontWeight: FontWeight.w800,
                letterSpacing: 2,
              ),
            ),
          );
        }
      }
    }

    return RichText(
      textAlign: TextAlign.center,
      text: TextSpan(
        style: const TextStyle(
          color: Color(0xFF2D2D2D),
          fontSize: 17,
          fontWeight: FontWeight.w500,
          height: 1.5,
          ),
        children: spans,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Текущие варианты для текущего пропуска
    final currentBlanks = widget.blanks[_currentBlankIndex];
    final currentOptions = currentBlanks.options;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Текст с пропусками — белый контейнер
        RepaintBoundary(
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            margin: const EdgeInsets.only(bottom: 20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.1),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: _buildTextWithBlanks(),
          ),
        ),

        // Индикатор пропусков (если больше одного)
        if (widget.blanks.length > 1 && !_isChecked)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(widget.blanks.length, (i) {
                final isFilled = _selectedAnswers[i] != null;
                final isCurrent = i == _currentBlankIndex;
                return Container(
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: isCurrent ? 10 : 8,
                  height: isCurrent ? 10 : 8,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isFilled
                        ? const Color(0xFF00BCD4)
                        : isCurrent
                        ? const Color(0xFF8B5CF6)
                        : Colors.white.withValues(alpha: 0.5),
                  ),
                );
              }),
            ),
          ),

        // Варианты ответов для текущего пропуска
        if (!_isChecked)
          ...List.generate(currentOptions.length, (index) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: AnswerSelectionBuilder(
                selectedIndex: _currentSelection,
                index: index,
                builder: (context, isSelected) {
                  return AnswerOptionButton(
                    text: currentOptions[index],
                    state: isSelected
                        ? AnswerOptionState.selected
                        : AnswerOptionState.idle,
                    onTap: () => _selectOption(index),
                  );
                },
              ),
            );
          }),

        // После проверки — показываем все варианты с результатами для всех пропусков
        if (_isChecked)
          ...List.generate(widget.blanks.length, (blankIdx) {
            final blank = widget.blanks[blankIdx];
            final selected = _selectedAnswers[blankIdx]!;
            final isCorrect = _blankResults[blankIdx] == true;

            // Текст: либо просто выбранное слово (если правильно),
            // либо "выбранное → правильное" (если ошибка).
            final label = isCorrect
                ? blank.options[selected]
                : '${blank.options[selected]} → ${blank.options[blank.correctIndex]}';

            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: AnswerOptionButton(
                text: label,
                state: isCorrect
                    ? AnswerOptionState.correct
                    : AnswerOptionState.wrong,
              ),
            );
          }),

        // Объяснение при ошибке
        if (_isChecked && !_isAllCorrect! && widget.explanation != null)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(top: 8, bottom: 16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.orange.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.info_outline, color: Colors.orange, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    widget.explanation!,
                    style: const TextStyle(color: Colors.white, fontSize: 14),
                  ),
                ),
              ],
            ),
          ),

        const SizedBox(height: 16),

        // Кнопки
        if (!_isChecked)
          ValueListenableBuilder<int?>(
            valueListenable: _currentSelection,
            builder: (context, selected, _) {
              if (_allBlanksFilled) return _buildCheckButton(true);
              if (selected != null) return _buildConfirmBlankButton();
              return _buildCheckButton(false);
            },
          )
        else if (_isAllCorrect!)
          _buildNextButton()
        else
          _buildRetryButtons(),
      ],
    );
  }

  /// Кнопка «Подтвердить» для текущего пропуска (переход к следующему)
  Widget _buildConfirmBlankButton() {
    // Если это последний пропуск и выбор сделан — показываем «Проверить»
    if (_currentBlankIndex == widget.blanks.length - 1) {
      return _buildCheckButtonWithConfirm();
    }

    return Container(
      width: double.infinity,
      height: 56,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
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
            onTap: _confirmCurrentBlank,
            borderRadius: BorderRadius.circular(25),
            child: const Center(
              child: Text(
                'ДАЛЕЕ',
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

  /// Кнопка для последнего пропуска — подтверждает выбор и сразу проверяет
  Widget _buildCheckButtonWithConfirm() {
    return Container(
      width: double.infinity,
      height: 56,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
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
            onTap: () {
              _confirmCurrentBlank();
              _checkAnswer();
            },
            borderRadius: BorderRadius.circular(25),
            child: const Center(
              child: Text(
                'ПРОВЕРИТЬ',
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

  Widget _buildCheckButton(bool isActive) {
    return Container(
      width: double.infinity,
      height: 56,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: isActive
            ? const LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [Color(0xFFFF6B9D), Color(0xFF00BCD4)],
              )
            : null,
        color: isActive ? null : Colors.grey.withValues(alpha: 0.3),
      ),
      child: Container(
        margin: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(25),
          color: isActive
              ? const Color(0xFF5B3D8A)
              : Colors.grey.withValues(alpha: 0.5),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: isActive ? _checkAnswer : null,
            borderRadius: BorderRadius.circular(25),
            child: Center(
              child: Text(
                'ПРОВЕРИТЬ',
                style: TextStyle(
                  color: isActive ? Colors.white : Colors.grey,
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

  Widget _buildNextButton() {
    return Container(
      width: double.infinity,
      height: 56,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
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

  Widget _buildRetryButtons() {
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
}
