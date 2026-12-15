import 'package:flutter/foundation.dart';

/// Build-time environment configuration injected via `--dart-define`.
class AppEnv {
  AppEnv._();

  static const String amapWebKey = String.fromEnvironment(
    'AMAP_WEB_KEY',
  );
  static const String amapAndroidKey = String.fromEnvironment(
    'AMAP_ANDROID_KEY',
  );
  static const String amapIosKey = String.fromEnvironment(
    'AMAP_IOS_KEY',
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

  static String get amapNativeMapKey {
    if (kIsWeb) return '';
    return switch (defaultTargetPlatform) {
      TargetPlatform.android => amapAndroidKey.trim(),
      TargetPlatform.iOS => amapIosKey.trim(),
      _ => '',
    };
  }

  static bool get hasAmapNativeMapKey => amapNativeMapKey.isNotEmpty;

  static bool get hasLlmKey => llmApiKey.trim().isNotEmpty;
}
