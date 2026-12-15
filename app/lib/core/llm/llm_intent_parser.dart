import 'dart:convert';

import 'package:dio/dio.dart';

import '../config/app_env.dart';
import 'decision_query.dart';
import 'local_rule_intent_parser.dart';

class IntentParseException implements Exception {
  const IntentParseException(this.message);
  final String message;

  @override
  String toString() => message;
}

abstract interface class IntentParserService {
  Future<DecisionQuery> parse(
    String userInput, {
    List<String> activeChips = const <String>[],
  });
}

/// Calls an OpenAI-compatible Chat Completions endpoint for structured JSON intent parsing.
class OpenAiCompatibleIntentParser implements IntentParserService {
  OpenAiCompatibleIntentParser({
    Dio? dio,
    String? baseUrl,
    String? apiKey,
    String? model,
    IntentParserService? fallbackParser,
  })  : _dio = dio ?? Dio(),
        _baseUrl = (baseUrl ?? AppEnv.llmBaseUrl).replaceAll(RegExp(r'/+$'), ''),
        _apiKey = apiKey ?? AppEnv.llmApiKey,
        _model = model ?? AppEnv.llmModel,
        _fallbackParser = fallbackParser ?? const LocalRuleIntentParser();

  final Dio _dio;
  final String _baseUrl;
  final String _apiKey;
  final String _model;
  final IntentParserService _fallbackParser;

  static const String _systemPrompt = '''
你是「味迹 TasteTrail」餐饮决策意图解析器。
请把用户的自然语言觅食描述解析为严格 JSON 对象，不要输出任何额外文字或解释。
字段规范：
{
  "maxPrice": int | null,          // 人均预算上限（人民币元）
  "flavors": string[],             // 口味/温度要求，例如 ["热乎", "不辣", "清淡"]
  "categories": string[],          // 菜系或品类，例如 ["粤菜", "火锅", "面馆"]
  "minDaysAgo": int | null,        // 要求至少多少天没去过
  "partySize": int | null,         // 用餐人数
  "walkingMinutes": int | null,    // 期望步行可达分钟数
  "keywords": string[],            // 关键菜品/场景词
  "suggestedDirections": string[]  // 2-3 个适合外部探索的菜系方向（用于 0 匹配兜底）
}
''';

  @override
  Future<DecisionQuery> parse(
    String userInput, {
    List<String> activeChips = const <String>[],
  }) async {
    final String trimmed = userInput.trim();
    if (trimmed.isEmpty) {
      return const DecisionQuery().mergeWithChips(activeChips);
    }

    if (_apiKey.trim().isEmpty) {
      return _fallbackParser.parse(trimmed, activeChips: activeChips);
    }

    try {
      final Response<dynamic> response = await _dio.post<dynamic>(
        '$_baseUrl/chat/completions',
        options: Options(
          headers: <String, String>{
            'Authorization': 'Bearer $_apiKey',
            'Content-Type': 'application/json',
          },
          sendTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 15),
        ),
        data: <String, dynamic>{
          'model': _model,
          'temperature': 0.1,
          'response_format': const <String, String>{'type': 'json_object'},
          'messages': <Map<String, String>>[
            const <String, String>{'role': 'system', 'content': _systemPrompt},
            <String, String>{'role': 'user', 'content': trimmed},
          ],
        },
      );

      final Map<String, dynamic> decoded = extractJsonFromResponse(
        response.data,
      );
      return DecisionQuery.fromJson(decoded, rawText: trimmed)
          .mergeWithChips(activeChips);
    } on DioException {
      return _fallbackParser.parse(trimmed, activeChips: activeChips);
    } on FormatException {
      return _fallbackParser.parse(trimmed, activeChips: activeChips);
    }
  }

  /// Extracts JSON payload from standard OpenAI Chat Completions response data.
  static Map<String, dynamic> extractJsonFromResponse(dynamic data) {
    if (data is! Map<String, dynamic>) {
      throw const FormatException('响应体不是 JSON 对象');
    }
    final dynamic choices = data['choices'];
    if (choices is! List || choices.isEmpty) {
      throw const FormatException('缺少 choices 字段');
    }
    final dynamic first = choices.first;
    final dynamic message = first is Map ? first['message'] : null;
    final String? content = message is Map ? message['content'] as String? : null;
    if (content == null || content.trim().isEmpty) {
      throw const FormatException('模型返回内容为空');
    }

    String cleaned = content.trim();
    if (cleaned.startsWith('```')) {
      cleaned = cleaned
          .replaceFirst(RegExp(r'^```(?:json)?\s*'), '')
          .replaceFirst(RegExp(r'\s*```$'), '')
          .trim();
    }

    final dynamic parsed = jsonDecode(cleaned);
    if (parsed is! Map<String, dynamic>) {
      throw const FormatException('模型输出不是 JSON 对象');
    }
    return parsed;
  }
}
