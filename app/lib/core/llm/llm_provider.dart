import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'ai_recommender_service.dart';
import 'llm_config.dart';
import 'llm_config_provider.dart';

part 'llm_provider.g.dart';

@Riverpod(keepAlive: true)
AiRecommenderService aiRecommenderService(Ref ref) {
  final LlmConfig config = ref.watch(llmConfigControllerProvider);
  return OpenAiCompatibleRecommenderService(config: config);
}
