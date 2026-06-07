import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';

/// Состояние варианта ответа.
enum AnswerOptionState { idle, selected, correct, wrong }

/// Универсальная кнопка-капсула для вариантов ответа.
///
/// Используется в [MultiChoiceTaskWidget] и [FillInBlankTaskWidget].
///
/// ВАЖНО ДЛЯ ПРОИЗВОДИТЕЛЬНОСТИ:
///   • Без AnimatedContainer — мгновенная смена цвета (на 60fps глаз
///     не успевает заметить «прыжок», зато не идёт интерполяция blur).
///   • Обычный выбор без blur/glow; после проверки — лёгкая inset-имитация.
///   • RepaintBoundary вокруг — изменение одного варианта не инвалидирует
///     layer соседей.
///   • Декорации хранятся статически и не пересоздаются на каждый build.
class AnswerOptionButton extends StatelessWidget {
  final String text;
  final AnswerOptionState state;
  final VoidCallback? onTap;

  const AnswerOptionButton({
    super.key,
    required this.text,
    required this.state,
    this.onTap,
  });

  // ─────────── ПАЛИТРА ───────────
  static const Color idleBg = Color(0xFFFFF3E9);
  static const Color idleText = Color(0xFF4B335F);
  static const Color selectedFrom = Color(0xFF4F46E5);
  static const Color selectedTo = Color(0xFF0EA5E9);
  static const Color wrongBg = Color(0xFFFF334B);
  static const Color correctBg = Color(0xFF43F2DA);
  static const Color correctText = Color(0xFF193B45);
  static const Color _selectedBorder = Color(0xFF7DD3FC);
  static const Color _wrongBorder = Color(0xFFFF7180);
  static const Color _correctBorder = Color(0xFF86FFF0);
  static const Color _idleBorder = Color(0xFFFFE8D8);

  // ─────────── decorations (не пересоздаются на rebuild) ───────────
  static const BorderRadius _radius = BorderRadius.all(Radius.circular(30));

  static const LinearGradient _selectedGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [selectedFrom, selectedTo],
  );

  static const LinearGradient _wrongGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [Color(0xFFFF384E), Color(0xFFFF2E48)],
  );

  static const LinearGradient _correctGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [Color(0xFF3EF0D7), Color(0xFF45F8DD)],
  );

  // Idle — без тени вообще (на градиентном фоне игры она и так не видна,
  // а blur — самая дорогая операция в Flutter).
  static const BoxDecoration _idleDecoration = BoxDecoration(
    color: idleBg,
    borderRadius: _radius,
    border: Border.fromBorderSide(BorderSide(color: _idleBorder, width: 1.5)),
  );

  // Selected — градиент + недорогой border вместо glow/blur на каждом тапе.
  static const BoxDecoration _selectedDecoration = BoxDecoration(
    gradient: _selectedGradient,
    borderRadius: _radius,
    border: Border.fromBorderSide(BorderSide(color: _selectedBorder, width: 2)),
  );

  static const BoxDecoration _correctDecoration = BoxDecoration(
    gradient: _correctGradient,
    borderRadius: _radius,
    border: Border.fromBorderSide(BorderSide(color: _correctBorder, width: 2)),
  );

  static const BoxDecoration _wrongDecoration = BoxDecoration(
    gradient: _wrongGradient,
    borderRadius: _radius,
    border: Border.fromBorderSide(BorderSide(color: _wrongBorder, width: 2)),
  );

  static const BoxDecoration _correctInsetDecoration = BoxDecoration(
    borderRadius: _radius,
    gradient: LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0x4A062E34), Color(0x00062E34), Color(0x33FFFFFF)],
      stops: [0, 0.42, 1],
    ),
    border: Border.fromBorderSide(BorderSide(color: Color(0x6686FFF0))),
  );

  static const BoxDecoration _wrongInsetDecoration = BoxDecoration(
    borderRadius: _radius,
    gradient: LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0x5A4A0610), Color(0x004A0610), Color(0x2EFFFFFF)],
      stops: [0, 0.42, 1],
    ),
    border: Border.fromBorderSide(BorderSide(color: Color(0x66FFB1B8))),
  );

  static const EdgeInsets _padding = EdgeInsets.symmetric(
    horizontal: 20,
    vertical: 15,
  );

  static const TextStyle _idleTextStyle = TextStyle(
    color: idleText,
    fontSize: 15,
    fontWeight: FontWeight.w700,
    height: 1.15,
  );

  static const TextStyle _whiteTextStyle = TextStyle(
    color: Colors.white,
    fontSize: 15,
    fontWeight: FontWeight.w700,
    height: 1.15,
  );

  static const TextStyle _correctTextStyle = TextStyle(
    color: correctText,
    fontSize: 15,
    fontWeight: FontWeight.w700,
    height: 1.15,
  );

  @override
  Widget build(BuildContext context) {
    final BoxDecoration decoration;
    final BoxDecoration? foregroundDecoration;
    final TextStyle textStyle;

    switch (state) {
      case AnswerOptionState.idle:
        decoration = _idleDecoration;
        foregroundDecoration = null;
        textStyle = _idleTextStyle;
        break;
      case AnswerOptionState.selected:
        decoration = _selectedDecoration;
        foregroundDecoration = null;
        textStyle = _whiteTextStyle;
        break;
      case AnswerOptionState.correct:
        decoration = _correctDecoration;
        foregroundDecoration = _correctInsetDecoration;
        textStyle = _correctTextStyle;
        break;
      case AnswerOptionState.wrong:
        decoration = _wrongDecoration;
        foregroundDecoration = _wrongInsetDecoration;
        textStyle = _whiteTextStyle;
        break;
    }

    return RepaintBoundary(
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          width: double.infinity,
          constraints: const BoxConstraints(minHeight: 66),
          padding: _padding,
          decoration: decoration,
          foregroundDecoration: foregroundDecoration,
          alignment: Alignment.center,
          child: Text(text, textAlign: TextAlign.center, style: textStyle),
        ),
      ),
    );
  }
}

class AnswerSelectionBuilder extends StatefulWidget {
  final ValueListenable<int?> selectedIndex;
  final int index;
  final Widget Function(BuildContext context, bool isSelected) builder;

  const AnswerSelectionBuilder({
    super.key,
    required this.selectedIndex,
    required this.index,
    required this.builder,
  });

  @override
  State<AnswerSelectionBuilder> createState() => _AnswerSelectionBuilderState();
}

class _AnswerSelectionBuilderState extends State<AnswerSelectionBuilder> {
  late bool _isSelected;

  @override
  void initState() {
    super.initState();
    _isSelected = _computeIsSelected();
    widget.selectedIndex.addListener(_handleSelectionChanged);
  }

  @override
  void didUpdateWidget(covariant AnswerSelectionBuilder oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedIndex != widget.selectedIndex) {
      oldWidget.selectedIndex.removeListener(_handleSelectionChanged);
      widget.selectedIndex.addListener(_handleSelectionChanged);
    }
    _isSelected = _computeIsSelected();
  }

  @override
  void dispose() {
    widget.selectedIndex.removeListener(_handleSelectionChanged);
    super.dispose();
  }

  bool _computeIsSelected() => widget.selectedIndex.value == widget.index;

  void _handleSelectionChanged() {
    final nextIsSelected = _computeIsSelected();
    if (nextIsSelected == _isSelected) return;
    setState(() {
      _isSelected = nextIsSelected;
    });
  }

  @override
  Widget build(BuildContext context) {
    return widget.builder(context, _isSelected);
  }
}
