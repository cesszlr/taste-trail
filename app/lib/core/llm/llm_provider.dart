import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'llm_intent_parser.dart';

part 'llm_provider.g.dart';

@Riverpod(keepAlive: true)
IntentParserService intentParserService(Ref ref) => OpenAiCompatibleIntentParser();
