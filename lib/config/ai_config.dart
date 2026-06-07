class AiConfig {
  /// Android emulator reaches the host machine through 10.0.2.2.
  /// For iOS simulator/web/desktop override with:
  /// flutter run --dart-define=AI_TUTOR_BASE_URL=http://127.0.0.1:8000
  static const String baseUrl = String.fromEnvironment(
    'AI_TUTOR_BASE_URL',
    defaultValue: 'http://10.0.2.2:8000',
  );
}
