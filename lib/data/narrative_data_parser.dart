import '../models/narrative_model.dart';
import 'planet_narrative_data.dart';

/// Конвертирует данные из [planetNarrativeData] в объект [PlanetNarrative]
/// для указанной планеты.
///
/// Возвращает null, если для планеты нет данных.
PlanetNarrative? parseNarrativeForPlanet(String planetId) {
  final raw = planetNarrativeData[planetId];
  if (raw == null) return null;

  final startNarratives = _parseNarrativeBlocks(raw['начало']);
  final theoryBlocks = _parseTheoryBlocks(raw['теория']);
  final endNarratives = _parseNarrativeBlocks(raw['конец']);

  if (startNarratives.isEmpty && theoryBlocks.isEmpty && endNarratives.isEmpty) {
    return null;
  }

  return PlanetNarrative(
    startNarratives: startNarratives,
    theoryBlocks: theoryBlocks,
    endNarratives: endNarratives,
  );
}

List<NarrativeBlock> _parseNarrativeBlocks(dynamic rawList) {
  if (rawList == null || rawList is! List) return [];

  return (rawList as List<Map<String, dynamic>>).map((raw) {
    return NarrativeBlock(
      text: raw['текст'] as String,
      characterImage: raw['картинка'] as String,
    );
  }).toList();
}

List<TheoryBlock> _parseTheoryBlocks(dynamic rawList) {
  if (rawList == null || rawList is! List) return [];

  return (rawList as List<Map<String, dynamic>>).map((raw) {
    return TheoryBlock(
      title: raw['заголовок'] as String,
      text: raw['текст'] as String,
      highlightedWords: raw['выделение'] != null
          ? List<String>.from(raw['выделение'] as List)
          : const [],
    );
  }).toList();
}
