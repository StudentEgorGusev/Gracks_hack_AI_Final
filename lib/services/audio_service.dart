import 'package:audioplayers/audioplayers.dart';

/// Сервис для воспроизведения звуков в приложении.
/// Синглтон — один экземпляр на всё приложение.
class AudioService {
  AudioService._internal();
  static final AudioService _instance = AudioService._internal();
  factory AudioService() => _instance;

  // Отдельные плееры для разных типов звуков,
  // чтобы они не прерывали друг друга
  final AudioPlayer _sfxPlayer = AudioPlayer();
  final AudioPlayer _voicePlayer = AudioPlayer();

  /// Воспроизвести звук кнопки
  Future<void> playButton() async {
    await _sfxPlayer.stop();
    await _sfxPlayer.play(AssetSource('audio/Button.wav'));
  }

  /// Воспроизвести звук правильного ответа
  Future<void> playCorrectAnswer() async {
    await _sfxPlayer.stop();
    await _sfxPlayer.play(AssetSource('audio/correct_answer.wav'));
  }

  /// Воспроизвести звук неправильного ответа
  Future<void> playWrongAnswer() async {
    await _sfxPlayer.stop();
    await _sfxPlayer.play(AssetSource('audio/wrong_answer.mp3'));
  }

  /// Воспроизвести звук завершения уровня (3 звезды)
  Future<void> playLevelDone() async {
    await _sfxPlayer.stop();
    await _sfxPlayer.play(AssetSource('audio/level_done.wav'));
  }

  /// Воспроизвести голос Гракса (для интро)
  Future<void> playGraxSpeech(int slideIndex) async {
    await _voicePlayer.stop();
    switch (slideIndex) {
      case 0:
        await _voicePlayer.play(AssetSource('audio/Grax_speech1.mp3'));
        break;
      case 1:
        await _voicePlayer.play(AssetSource('audio/Grax_speech2.mp3'));
        break;
      case 2:
        await _voicePlayer.play(AssetSource('audio/Grax_speech3.mp3'));
        break;
      case 3:
        await _voicePlayer.play(AssetSource('audio/Grax_speech1.mp3'));
        break;
    }
  }

  /// Остановить голос (при выходе из интро)
  Future<void> stopVoice() async {
    await _voicePlayer.stop();
  }

  /// Освободить ресурсы
  Future<void> dispose() async {
    await _sfxPlayer.dispose();
    await _voicePlayer.dispose();
  }
}