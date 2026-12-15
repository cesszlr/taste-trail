import 'decision_query.dart';
import 'llm_intent_parser.dart';

/// Deterministic offline/no-key parser for natural language food queries.
class LocalRuleIntentParser implements IntentParserService {
  const LocalRuleIntentParser();

  static const List<String> _knownCategories = <String>[
    '中餐',
    '粉面快餐',
    '粉面',
    '快餐',
    '粤菜',
    '砂锅',
    '潮汕火锅',
    '火锅',
    '日式烧鸟',
    '烧鸟',
    '日料',
    '本帮菜',
    '本帮',
    '川渝菜',
    '川菜',
    '湘菜',
    '面馆',
    '咖啡',
    '烘焙',
    '甜品',
    '云南',
    '贵州',
    '烧烤',
    '小龙虾',
    '早茶',
    '茶餐厅',
  ];

  static const List<String> _warmKeywords = <String>['热', '汤', '煲', '锅'];

  @override
  Future<DecisionQuery> parse(
    String userInput, {
    List<String> activeChips = const <String>[],
  }) async {
    return parseSync(userInput, activeChips: activeChips);
  }

  DecisionQuery parseSync(
    String userInput, {
    List<String> activeChips = const <String>[],
  }) {
    final String trimmed = userInput.trim();
    if (trimmed.isEmpty) {
      return const DecisionQuery().mergeWithChips(activeChips);
    }

    int? maxPrice;
    final RegExp priceRegex = RegExp(
      r'(?:人均|预算|不超过|低于|最多|¥|￥)\s*(\d{2,4})|(\d{2,4})\s*(?:元|块)?\s*(?:以内|内|以下)',
    );
    final RegExpMatch? priceMatch = priceRegex.firstMatch(trimmed);
    if (priceMatch != null) {
      final String? rawNum = priceMatch.group(1) ?? priceMatch.group(2);
      if (rawNum != null) {
        maxPrice = int.tryParse(rawNum);
      }
    }

    int? minDaysAgo;
    final RegExp daysRegex = RegExp(r'(\d+)\s*天\s*(?:\+|以上)?\s*(?:没去|未去|没吃)');
    final RegExpMatch? daysMatch = daysRegex.firstMatch(trimmed);
    if (daysMatch != null) {
      minDaysAgo = int.tryParse(daysMatch.group(1)!);
    }

    int? partySize;
    final RegExp partyRegex = RegExp(r'(\d+)\s*(?:个人|人)');
    final RegExpMatch? partyMatch = partyRegex.firstMatch(trimmed);
    if (partyMatch != null) {
      partySize = int.tryParse(partyMatch.group(1)!);
    }

    int? walkingMinutes;
    final RegExp walkRegex = RegExp(r'步行\s*(\d+)\s*分钟');
    final RegExpMatch? walkMatch = walkRegex.firstMatch(trimmed);
    if (walkMatch != null) {
      walkingMinutes = int.tryParse(walkMatch.group(1)!);
    }

    final List<String> flavors = <String>[];
    final Set<String> keywords = <String>{};

    if (trimmed.contains('不辣') ||
        trimmed.contains('免辣') ||
        trimmed.contains('清淡') ||
        trimmed.contains('少辣')) {
      flavors.add('不辣');
    }
    if (trimmed.contains('热乎') ||
        trimmed.contains('喝汤') ||
        trimmed.contains('热汤') ||
        trimmed.contains('暖胃')) {
      flavors.add('热乎');
      keywords.addAll(_warmKeywords);
    }

    final List<String> categories = <String>[];
    for (final String cat in _knownCategories) {
      if (trimmed.contains(cat) && !categories.contains(cat)) {
        categories.add(cat);
      }
    }

    // Extract residual dish/scene keywords after stripping structural phrases.
    String residual = trimmed
        .replaceAll(priceRegex, ' ')
        .replaceAll(daysRegex, ' ')
        .replaceAll(partyRegex, ' ')
        .replaceAll(walkRegex, ' ');
    for (final String cat in categories) {
      residual = residual.replaceAll(cat, ' ');
    }
    for (final String stop in const <String>[
      '想吃点',
      '想吃',
      '吃点',
      '来点',
      '找一家',
      '推荐',
      '热乎的',
      '热乎',
      '喝汤',
      '热汤',
      '暖胃',
      '不辣',
      '免辣',
      '清淡',
      '少辣',
      '老店',
      '附近',
      '以内',
      '以下',
      '人均',
      '预算',
      '的',
      '和',
      '与',
      '或',
    ]) {
      residual = residual.replaceAll(stop, ' ');
    }

    final Iterable<String> tokens = residual
        .split(RegExp(r'[\s,，、。！!？?；;~～]+'))
        .map((String s) => s.trim())
        .where((String s) => s.length >= 2);
    keywords.addAll(tokens);

    final List<String> directions = <String>[
      if (categories.isNotEmpty) ...categories.take(2),
      if (categories.isEmpty && flavors.contains('热乎')) '热汤砂锅',
      if (categories.isEmpty) '社区口碑小馆',
    ];

    return DecisionQuery(
      rawText: trimmed,
      maxPrice: maxPrice,
      flavors: flavors,
      categories: categories,
      minDaysAgo: minDaysAgo,
      partySize: partySize,
      walkingMinutes: walkingMinutes,
      keywords: keywords.toList(growable: false),
      suggestedDirections: directions.take(3).toList(growable: false),
      usedLocalFallback: true,
    ).mergeWithChips(activeChips);
  }
}
