import 'dart:convert';
import 'dart:math';

import 'package:dio/dio.dart';

import '../../features/library/domain/shop_aggregate.dart';
import 'ai_recommendation_models.dart';
import 'llm_config.dart';
import 'shop_context_builder.dart';

abstract interface class AiRecommenderService {
  Future<AiRecommendationResult> recommend(AiRecommendationRequest request);

  Future<String> testConnection(LlmConfig config);
}

/// Single-shot OpenAI-compatible recommender using full compact shop context + weighted shuffle.
class OpenAiCompatibleRecommenderService implements AiRecommenderService {
  OpenAiCompatibleRecommenderService({
    required this.config,
    Dio? dio,
    this.random,
  }) : _dio = dio ?? Dio();

  final LlmConfig config;
  final Dio _dio;
  final Random? random;

  static const String _systemPrompt = '''
你是「味迹 TasteTrail」的私密美食推荐官。用户有一个自己记录的美食记忆库，你需要严格从本次提供的店铺列表（#1 ~ #N）中，综合以下维度为用户挑出最合适的至多 3 家店：
1. 用户即时需求与选中标签（做语义理解，不必死板字面匹配）；
2. 当前时间与用餐时段（如工作日午饭、周末晚饭、深夜宵夜）；
3. 店铺优先级与防遗忘回访：优先考虑「心头好」且久未回访（未去天数多）的老店，其次「可再去」与「想去」；
4. 多样性与适度随机性：候选充足时尽量给出不同角度的 3 个选择（例如：稳妥熟店 / 久违老店 / 惊喜探索），若某店带有 [本轮已推] 标记，除非没有其他合适选择否则尽量避开；
5. 绝不编造列表之外的店铺，所有推荐必须通过整数 index（对应列表中的 #index）引用。

如果列表中确实没有任何店铺符合用户的明确需求，picks 返回空数组 []，并在 suggestedDirections 中给出 2-3 个适合去高德地图或大众点评搜索的菜系/品类方向。

请仅输出严格 JSON 对象，不要输出任何额外解释或前后缀文本：
{
  "summary": "一句自然、贴心的总评（25字以内）",
  "picks": [
    {
      "index": 1,
      "role": "稳妥熟店",
      "reason": "结合用户需求、久未回访天数、必点菜或短评写的具体推荐理由（35字以内）"
    }
  ],
  "suggestedDirections": ["方向1", "方向2"]
}
''';

  @override
  Future<AiRecommendationResult> recommend(
    AiRecommendationRequest request,
  ) async {
    if (!config.isConfigured) {
      throw const AiRecommendException(
        AiRecommendErrorType.notConfigured,
        '尚未配置 AI 模型，请先前往「我的 → AI 模型配置」填写接口与密钥',
      );
    }

    final DateTime anchor = request.now ?? DateTime.now();
    final BuiltShopContext context = ShopContextBuilder.build(
      allShops: request.allShops,
      collectionId: request.collectionId,
      excludeShopIds: request.excludeShopIds,
      now: anchor,
      maxShops: request.maxPromptShops,
      random: random,
    );

    if (context.isEmpty) {
      return const AiRecommendationResult(
        picks: <AiRecommendedPick>[],
        summary: '当前范围还没有可推荐的店铺，先去记几家好店吧',
        suggestedDirections: <String>['热汤面馆', '社区口碑小馆'],
        eligibleShopCount: 0,
      );
    }

    final String userPrompt = _buildUserPrompt(
      request: request,
      context: context,
      anchor: anchor,
    );

    try {
      final Response<dynamic> response = await _dio.post<dynamic>(
        '${config.normalizedBaseUrl}/chat/completions',
        options: Options(
          headers: <String, String>{
            'Authorization': 'Bearer ${config.trimmedApiKey}',
            'Content-Type': 'application/json',
          },
          sendTimeout: const Duration(seconds: 15),
          receiveTimeout: const Duration(seconds: 40),
        ),
        data: <String, dynamic>{
          'model': config.trimmedModel,
          'temperature': 0.75,
          'messages': <Map<String, String>>[
            const <String, String>{'role': 'system', 'content': _systemPrompt},
            <String, String>{'role': 'user', 'content': userPrompt},
          ],
        },
      );

      final Map<String, dynamic> decoded = extractJsonFromResponse(
        response.data,
      );
      return parseRecommendationPayload(
        decoded,
        indexMap: context.indexMap,
        totalEligible: context.totalEligible,
        limit: request.limit,
      );
    } on AiRecommendException {
      rethrow;
    } on DioException catch (e) {
      throw mapDioException(e);
    } on FormatException catch (e) {
      throw AiRecommendException(
        AiRecommendErrorType.badResponse,
        '模型返回格式异常：${e.message}',
      );
    } catch (e) {
      throw AiRecommendException(
        AiRecommendErrorType.unknown,
        '推荐请求失败：$e',
      );
    }
  }

  @override
  Future<String> testConnection(LlmConfig config) async {
    if (!config.isConfigured) {
      throw const AiRecommendException(
        AiRecommendErrorType.notConfigured,
        '请完整填写接口地址、API Key 和模型名称',
      );
    }

    try {
      final Response<dynamic> response = await _dio.post<dynamic>(
        '${config.normalizedBaseUrl}/chat/completions',
        options: Options(
          headers: <String, String>{
            'Authorization': 'Bearer ${config.trimmedApiKey}',
            'Content-Type': 'application/json',
          },
          sendTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 20),
        ),
        data: <String, dynamic>{
          'model': config.trimmedModel,
          'temperature': 0.0,
          'max_tokens': 16,
          'messages': const <Map<String, String>>[
            <String, String>{
              'role': 'user',
              'content': '请只回复 OK',
            },
          ],
        },
      );

      final String content = extractMessageContent(response.data);
      return content.isEmpty ? '连接成功' : '连接成功（${config.trimmedModel}）';
    } on AiRecommendException {
      rethrow;
    } on DioException catch (e) {
      throw mapDioException(e);
    } on FormatException catch (e) {
      throw AiRecommendException(
        AiRecommendErrorType.badResponse,
        '响应格式异常：${e.message}',
      );
    }
  }

  static String _buildUserPrompt({
    required AiRecommendationRequest request,
    required BuiltShopContext context,
    required DateTime anchor,
  }) {
    const List<String> weekdays = <String>[
      '周一',
      '周二',
      '周三',
      '周四',
      '周五',
      '周六',
      '周日',
    ];
    final String weekday = weekdays[anchor.weekday - 1];
    final String mealSlot = switch (anchor.hour) {
      >= 5 && < 10 => '早餐',
      >= 10 && < 14 => '午餐',
      >= 14 && < 17 => '下午茶',
      >= 17 && < 21 => '晚餐',
      _ => '宵夜',
    };
    final String timeStr =
        '${anchor.year}-${anchor.month.toString().padLeft(2, '0')}-${anchor.day.toString().padLeft(2, '0')} '
        '$weekday ${anchor.hour.toString().padLeft(2, '0')}:${anchor.minute.toString().padLeft(2, '0')}（$mealSlot时段）';

    final String rawInput = request.userInput.trim();
    final String tagsStr = request.selectedTags.isEmpty
        ? '无'
        : request.selectedTags.join('、');

    final StringBuffer sb = StringBuffer()
      ..writeln('当前时间：$timeStr')
      ..writeln('集合范围：${request.collectionName}（共 ${context.totalEligible} 家可选，本次提供 ${context.entries.length} 家）')
      ..writeln('用户需求：${rawInput.isEmpty ? '暂未输入具体要求，帮我综合挑几家今天适合吃的' : rawInput}')
      ..writeln('选中标签：$tagsStr')
      ..writeln('期望数量：至多 ${request.limit} 家')
      ..writeln()
      ..writeln('【可选店铺列表】')
      ..writeln(context.promptText);
    return sb.toString();
  }

  /// Extracts text content from OpenAI-compatible Chat Completions response data.
  static String extractMessageContent(dynamic data) {
    if (data is! Map<String, dynamic>) {
      throw const FormatException('响应体不是 JSON 对象');
    }
    final dynamic choices = data['choices'];
    if (choices is! List || choices.isEmpty) {
      throw const FormatException('缺少 choices 字段');
    }
    final dynamic first = choices.first;
    final dynamic message = first is Map ? first['message'] : null;
    final dynamic content = message is Map ? message['content'] : null;
    if (content is! String || content.trim().isEmpty) {
      throw const FormatException('模型返回内容为空');
    }
    return content.trim();
  }

  /// Extracts JSON payload from Chat Completions response, tolerating markdown fences or wrapper prose.
  static Map<String, dynamic> extractJsonFromResponse(dynamic data) {
    String cleaned = extractMessageContent(data);
    if (cleaned.startsWith('```')) {
      cleaned = cleaned
          .replaceFirst(RegExp(r'^```(?:json)?\s*'), '')
          .replaceFirst(RegExp(r'\s*```$'), '')
          .trim();
    }

    dynamic parsed;
    try {
      parsed = jsonDecode(cleaned);
    } on FormatException {
      final int firstBrace = cleaned.indexOf('{');
      final int lastBrace = cleaned.lastIndexOf('}');
      if (firstBrace != -1 && lastBrace > firstBrace) {
        parsed = jsonDecode(cleaned.substring(firstBrace, lastBrace + 1));
      } else {
        rethrow;
      }
    }

    if (parsed is! Map<String, dynamic>) {
      throw const FormatException('模型输出不是 JSON 对象');
    }
    return parsed;
  }

  /// Maps raw JSON payload back to verified ShopAggregate entries, filtering hallucinated indexes.
  static AiRecommendationResult parseRecommendationPayload(
    Map<String, dynamic> json, {
    required Map<int, ShopAggregate> indexMap,
    required int totalEligible,
    int limit = 3,
  }) {
    final String summary = (json['summary']?.toString() ?? '').trim();
    final List<String> directions = <String>[];
    final dynamic rawDirs = json['suggestedDirections'];
    if (rawDirs is List) {
      for (final dynamic item in rawDirs) {
        final String text = item.toString().trim();
        if (text.isNotEmpty && !directions.contains(text)) {
          directions.add(text);
        }
      }
    }

    final List<AiRecommendedPick> picks = <AiRecommendedPick>[];
    final Set<String> seenShopIds = <String>{};
    final dynamic rawPicks = json['picks'];

    if (rawPicks is List) {
      for (final dynamic item in rawPicks) {
        if (picks.length >= limit) break;
        if (item is! Map) continue;
        final int? idx = _readInt(item['index']);
        if (idx == null) continue;
        final ShopAggregate? agg = indexMap[idx];
        if (agg == null || !seenShopIds.add(agg.shop.id)) continue;

        final String role = (item['role']?.toString() ?? '').trim();
        final String reason = (item['reason']?.toString() ?? '').trim();
        picks.add(
          AiRecommendedPick(
            aggregate: agg,
            roleLabel: role.isEmpty ? '精选推荐' : role,
            reason: reason.isEmpty ? '综合你的口味偏好与回访周期推荐' : reason,
          ),
        );
      }
    }

    return AiRecommendationResult(
      picks: picks,
      summary: summary.isNotEmpty
          ? summary
          : (picks.isNotEmpty ? '已结合你的口味与食迹为你挑好' : '记忆库里暂时没有特别匹配的店'),
      suggestedDirections: directions.isNotEmpty
          ? directions.take(3).toList(growable: false)
          : const <String>['热汤面馆', '社区口碑小馆'],
      eligibleShopCount: totalEligible,
    );
  }

  static int? _readInt(dynamic raw) {
    if (raw is int) return raw;
    if (raw is num) return raw.round();
    if (raw is String) {
      final String cleaned = raw.trim().replaceFirst('#', '');
      return int.tryParse(cleaned);
    }
    return null;
  }

  static AiRecommendException mapDioException(DioException e) {
    final int? statusCode = e.response?.statusCode;
    if (statusCode == 401 || statusCode == 403) {
      return const AiRecommendException(
        AiRecommendErrorType.auth,
        'API Key 无效或无访问权限，请检查模型配置',
      );
    }
    if (statusCode == 404) {
      return const AiRecommendException(
        AiRecommendErrorType.badResponse,
        '接口地址或模型名称不存在（404），请检查 Base URL 与 Model',
      );
    }
    if (statusCode == 429) {
      return const AiRecommendException(
        AiRecommendErrorType.rateLimit,
        '请求过于频繁或账号余额不足（429），请稍后再试',
      );
    }
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.sendTimeout ||
        e.type == DioExceptionType.receiveTimeout) {
      return const AiRecommendException(
        AiRecommendErrorType.network,
        '请求大模型超时，请检查网络连接后重试',
      );
    }
    if (e.type == DioExceptionType.connectionError) {
      return const AiRecommendException(
        AiRecommendErrorType.network,
        '无法连接到模型服务，请检查网络或 Base URL 是否正确',
      );
    }
    final String detail = statusCode != null ? '（HTTP $statusCode）' : '';
    return AiRecommendException(
      AiRecommendErrorType.unknown,
      '模型服务调用失败$detail，请稍后重试',
    );
  }
}
