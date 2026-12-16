import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'llm_config.dart';

part 'llm_config_provider.g.dart';

const String _llmBaseUrlPrefKey = 'taste_trail_llm_base_url';
const String _llmApiKeyPrefKey = 'taste_trail_llm_api_key';
const String _llmModelPrefKey = 'taste_trail_llm_model';

@Riverpod(keepAlive: true)
class LlmConfigController extends _$LlmConfigController {
  int _mutationEpoch = 0;

  @override
  LlmConfig build() {
    final int epoch = _mutationEpoch;
    _loadSaved(epoch);
    return const LlmConfig();
  }

  Future<void> _loadSaved(int expectedEpoch) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    if (!ref.mounted || expectedEpoch != _mutationEpoch) return;

    final String? baseUrl = prefs.getString(_llmBaseUrlPrefKey);
    final String? apiKey = prefs.getString(_llmApiKeyPrefKey);
    final String? model = prefs.getString(_llmModelPrefKey);

    if (baseUrl == null && apiKey == null && model == null) {
      return;
    }

    final LlmConfig loaded = LlmConfig(
      baseUrl: baseUrl ?? const LlmConfig().baseUrl,
      apiKey: apiKey ?? '',
      model: model ?? const LlmConfig().model,
    );
    if (ref.mounted && expectedEpoch == _mutationEpoch && state != loaded) {
      state = loaded;
    }
  }

  Future<void> save(LlmConfig config) async {
    _mutationEpoch++;
    final LlmConfig sanitized = LlmConfig(
      baseUrl: config.normalizedBaseUrl,
      apiKey: config.trimmedApiKey,
      model: config.trimmedModel,
    );
    state = sanitized;
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(_llmBaseUrlPrefKey, sanitized.baseUrl);
    await prefs.setString(_llmApiKeyPrefKey, sanitized.apiKey);
    await prefs.setString(_llmModelPrefKey, sanitized.model);
  }

  Future<void> clear() async {
    _mutationEpoch++;
    const LlmConfig defaults = LlmConfig();
    state = defaults;
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.remove(_llmBaseUrlPrefKey);
    await prefs.remove(_llmApiKeyPrefKey);
    await prefs.remove(_llmModelPrefKey);
  }
}
