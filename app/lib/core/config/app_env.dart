/// Build-time environment configuration injected via `--dart-define`.
class AppEnv {
  AppEnv._();

  static const String amapWebKey = String.fromEnvironment(
    'AMAP_WEB_KEY',
  );

  static const String llmBaseUrl = String.fromEnvironment(
    'LLM_BASE_URL',
    defaultValue: 'https://api.deepseek.com/v1',
  );
  static const String llmApiKey = String.fromEnvironment(
    'LLM_API_KEY',
  );
  static const String llmModel = String.fromEnvironment(
    'LLM_MODEL',
    defaultValue: 'deepseek-chat',
  );

  static bool get hasAmapKey => amapWebKey.trim().isNotEmpty;

  static bool get hasLlmKey => llmApiKey.trim().isNotEmpty;
}
