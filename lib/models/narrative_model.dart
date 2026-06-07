/// Один блок нарратива (реплика персонажа Гракса).
class NarrativeBlock {
  final String text;
  final String characterImage;

  const NarrativeBlock({
    required this.text,
    required this.characterImage,
  });
}

/// Один блок теории (обучающий экран перед заданиями).
class TheoryBlock {
  final String title;
  final String text;
  final List<String> highlightedWords; // слова, выделяемые зелёным

  const TheoryBlock({
    required this.title,
    required this.text,
    this.highlightedWords = const [],
  });
}

/// Контейнер нарратива/теории для одной планеты.
class PlanetNarrative {
  final List<NarrativeBlock> startNarratives;
  final List<TheoryBlock> theoryBlocks;
  final List<NarrativeBlock> endNarratives;

  const PlanetNarrative({
    required this.startNarratives,
    required this.theoryBlocks,
    required this.endNarratives,
  });
}
