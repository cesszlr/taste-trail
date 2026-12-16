/// Preset templates for popular OpenAI-compatible LLM providers.
class LlmProviderPreset {
  const LlmProviderPreset({
    required this.id,
    required this.label,
    required this.baseUrl,
    required this.defaultModel,
  });

  final String id;
  final String label;
  final String baseUrl;
  final String defaultModel;

  static const List<LlmProviderPreset> builtIn = <LlmProviderPreset>[
    LlmProviderPreset(
      id: 'deepseek',
      label: 'DeepSeek',
      baseUrl: 'https://api.deepseek.com/v1',
      defaultModel: 'deepseek-chat',
    ),
    LlmProviderPreset(
      id: 'openai',
      label: 'OpenAI',
      baseUrl: 'https://api.openai.com/v1',
      defaultModel: 'gpt-4o-mini',
    ),
    LlmProviderPreset(
      id: 'qwen',
      label: '通义千问',
      baseUrl: 'https://dashscope.aliyuncs.com/compatible-mode/v1',
      defaultModel: 'qwen-plus',
    ),
    LlmProviderPreset(
      id: 'zhipu',
      label: '智谱 GLM',
      baseUrl: 'https://open.bigmodel.cn/api/paas/v4',
      defaultModel: 'glm-4-flash',
    ),
  ];
}

/// User-configured OpenAI-compatible LLM settings stored locally on device.
class LlmConfig {
  const LlmConfig({
    this.baseUrl = 'https://api.deepseek.com/v1',
    this.apiKey = '',
    this.model = 'deepseek-chat',
  });

  final String baseUrl;
  final String apiKey;
  final String model;

  String get normalizedBaseUrl =>
      baseUrl.trim().replaceAll(RegExp(r'/+$'), '');

  String get trimmedApiKey => apiKey.trim();

  String get trimmedModel => model.trim();

  bool get isConfigured =>
      normalizedBaseUrl.isNotEmpty &&
      trimmedApiKey.isNotEmpty &&
      trimmedModel.isNotEmpty;

  String get maskedApiKey {
    final String key = trimmedApiKey;
    if (key.isEmpty) return '';
    if (key.length <= 8) return '••••••••';
    return '${key.substring(0, 4)}••••${key.substring(key.length - 4)}';
  }

  LlmConfig copyWith({
    String? baseUrl,
    String? apiKey,
    String? model,
  }) {
    return LlmConfig(
      baseUrl: baseUrl ?? this.baseUrl,
      apiKey: apiKey ?? this.apiKey,
      model: model ?? this.model,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is LlmConfig &&
        other.baseUrl == baseUrl &&
        other.apiKey == apiKey &&
        other.model == model;
  }

  @override
  int get hashCode => Object.hash(baseUrl, apiKey, model);
}
