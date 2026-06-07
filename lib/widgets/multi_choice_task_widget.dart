import 'package:flutter/material.dart';
import '../services/audio_service.dart';
import 'answer_option_button.dart';

class MultiChoiceTaskWidget extends StatefulWidget {
  final String question;
  final List<String> options;
  final int correctIndex;
  final String? explanation;
  final String? imagePath;
  final List<String>? optionImages;
  final VoidCallback onCorrect;
  final VoidCallback onIncorrect;
  final void Function(String selectedAnswer, String correctAnswer)? onMistake;

  const MultiChoiceTaskWidget({
    super.key,
    required this.question,
    required this.options,
    required this.correctIndex,
    this.explanation,
    this.imagePath,
    this.optionImages,
    required this.onCorrect,
    required this.onIncorrect,
    this.onMistake,
  });

  @override
  State<MultiChoiceTaskWidget> createState() => _MultiChoiceTaskWidgetState();
}

class _MultiChoiceTaskWidgetState extends State<MultiChoiceTaskWidget> {
  final AudioService _audio = AudioService();

  /// Индекс выбранного варианта живёт в ValueNotifier, а не в state —
  /// это позволяет пересобирать ТОЛЬКО задетые варианты через
  /// AnswerSelectionBuilder, не трогая остальное дерево виджета
  /// (карточку вопроса, кнопки и т.д.).
  final ValueNotifier<int?> _selectedIndex = ValueNotifier<int?>(null);

  bool _isChecked = false;
  bool? _isCorrect;

  @override
  void dispose() {
    _selectedIndex.dispose();
    super.dispose();
  }

  void _selectOption(int index) {
    if (_isChecked) return;
    // НЕТ setState — обновляется только ValueNotifier, ребилдятся
    // только варианты, у которых изменился selected/unselected статус.
    _selectedIndex.value = index;
  }

  void _checkAnswer() {
    if (_selectedIndex.value == null) return;

    setState(() {
      _isChecked = true;
      _isCorrect = _selectedIndex.value == widget.correctIndex;
    });

    // Воспроизводим звук правильного/неправильного ответа
    if (_isCorrect!) {
      _audio.playCorrectAnswer();
    } else {
      _audio.playWrongAnswer();
      widget.onMistake?.call(
        widget.options[_selectedIndex.value!],
        widget.options[widget.correctIndex],
      );
    }
  }

  void _onNextPressed() {
    if (_isCorrect == true) {
      widget.onCorrect();
    } else {
      widget.onIncorrect();
    }
  }

  void _onRetryPressed() {
    _selectedIndex.value = null;
    setState(() {
      _isChecked = false;
      _isCorrect = null;
    });
  }

  /// Карточка вопроса (статичный контент: текст + опциональная картинка).
  /// Вынесена отдельно, чтобы её можно было обернуть в RepaintBoundary.
  Widget _buildQuestionCard() {
    return Container(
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
      child: Column(
        children: [
          if (widget.imagePath != null) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.asset(
                widget.imagePath!,
                width: double.infinity,
                height: 140,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) =>
                    const SizedBox.shrink(),
              ),
            ),
            const SizedBox(height: 12),
          ],
          Text(
            widget.question,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Color(0xFF2D2D2D),
              fontSize: 17,
              fontWeight: FontWeight.w500,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  /// Состояние варианта (используется ПОСЛЕ проверки, когда
  /// все варианты пересобираются через обычный setState).
  AnswerOptionState _checkedStateFor(int index) {
    if (index == widget.correctIndex) return AnswerOptionState.correct;
    if (index == _selectedIndex.value && !_isCorrect!) {
      return AnswerOptionState.wrong;
    }
    return AnswerOptionState.idle;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Карточка вопроса статична — изолируем её layer, чтобы при тапе
        // на варианты ответа Flutter не перерисовывал её shadow/blur.
        RepaintBoundary(child: _buildQuestionCard()),

        // Варианты ответов
        if (widget.optionImages != null &&
            widget.optionImages!.length == widget.options.length)
          _buildImageOptions()
        else
          ..._buildTextOptions(),

        // Объяснение
        if (_isChecked && !_isCorrect! && widget.explanation != null)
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

        // Кнопка ПРОВЕРИТЬ - по макету
        if (!_isChecked)
          _buildCheckButton()
        else if (_isCorrect!)
          _buildNextButton()
        else
          _buildRetryButtons(),
      ],
    );
  }

  // Текстовые варианты.
  //
  // До проверки — каждый вариант обёрнут в AnswerSelectionBuilder и
  // слушает _selectedIndex. При тапе перерисовывается ТОЛЬКО старый
  // выбранный + новый выбранный, остальное дерево не трогается.
  // Это критично для FPS: setState родителя не вызывается вовсе.
  List<Widget> _buildTextOptions() {
    return List.generate(widget.options.length, (index) {
      final optionText = widget.options[index];

      // После проверки — статичное состояние, никакого слушателя не нужно.
      if (_isChecked) {
        final state = _checkedStateFor(index);
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: AnswerOptionButton(text: optionText, state: state),
        );
      }

      // До проверки — изолированный rebuild.
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: AnswerSelectionBuilder(
          selectedIndex: _selectedIndex,
          index: index,
          builder: (context, isSelected) {
            return AnswerOptionButton(
              text: optionText,
              state: isSelected
                  ? AnswerOptionState.selected
                  : AnswerOptionState.idle,
              onTap: () => _selectOption(index),
            );
          },
        ),
      );
    });
  }

  // Варианты-картинки — сетка 2×N
  Widget _buildImageOptions() {
    final images = widget.optionImages!;
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 0.85,
      ),
      itemCount: images.length,
      itemBuilder: (context, index) {
        // Картинку и подпись считаем 1 раз.
        final imageStack = _buildImageTileContent(index);

        // После проверки — статика.
        if (_isChecked) {
          final state = _checkedStateFor(index);
          final accent = _accentForState(state, isSelected: false);
          return GestureDetector(
            child: RepaintBoundary(
              child: Container(
                decoration: _imageTileDecoration(accent: accent),
                child: imageStack,
              ),
            ),
          );
        }

        // До проверки — обновляем только плитки, где изменился selected-флаг.
        return AnswerSelectionBuilder(
          selectedIndex: _selectedIndex,
          index: index,
          builder: (context, isSelected) {
            final accent = _accentForState(
              isSelected ? AnswerOptionState.selected : AnswerOptionState.idle,
              isSelected: isSelected,
            );
            return GestureDetector(
              onTap: () => _selectOption(index),
              child: RepaintBoundary(
                child: Container(
                  decoration: _imageTileDecoration(accent: accent),
                  child: imageStack,
                ),
              ),
            );
          },
        );
      },
    );
  }

  /// Цвет акцента для плитки-картинки.
  Color _accentForState(AnswerOptionState state, {required bool isSelected}) {
    switch (state) {
      case AnswerOptionState.selected:
        return AnswerOptionButton.selectedFrom;
      case AnswerOptionState.correct:
        return AnswerOptionButton.correctBg;
      case AnswerOptionState.wrong:
        return AnswerOptionButton.wrongBg;
      case AnswerOptionState.idle:
        return isSelected
            ? AnswerOptionButton.selectedFrom
            : Colors.white.withValues(alpha: 0.3);
    }
  }

  /// Декорация для плитки-картинки: только цветная рамка, без blur/shadow.
  BoxDecoration _imageTileDecoration({required Color accent}) {
    return BoxDecoration(
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: accent, width: 3),
    );
  }

  /// Содержимое плитки-картинки (картинка + подпись + иконка результата).
  /// Выделено в отдельный метод, чтобы не пересоздавалось без нужды.
  Widget _buildImageTileContent(int index) {
    final images = widget.optionImages!;
    return Stack(
      children: [
        // Картинка
        ClipRRect(
          borderRadius: BorderRadius.circular(13),
          child: Image.asset(
            images[index],
            width: double.infinity,
            height: double.infinity,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) => Container(
              color: Colors.grey[300],
              child: const Center(
                child: Icon(Icons.image, size: 40, color: Colors.grey),
              ),
            ),
          ),
        ),
        // Подпись внизу
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: BoxDecoration(
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(13),
              ),
              color: Colors.black.withValues(alpha: 0.6),
            ),
            child: Text(
              widget.options[index],
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ),
      ],
    );
  }

  // Кнопка ПРОВЕРИТЬ - фиолетовая с градиентной обводкой.
  // Обёрнута в ValueListenableBuilder, чтобы её активность переключалась
  // без setState всего виджета.
  Widget _buildCheckButton() {
    return ValueListenableBuilder<int?>(
      valueListenable: _selectedIndex,
      builder: (context, selected, _) =>
          _buildCheckButtonInner(selected != null),
    );
  }

  Widget _buildCheckButtonInner(bool isActive) {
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

  // Кнопка Следующее задание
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

  // Кнопки при неправильном ответе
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
