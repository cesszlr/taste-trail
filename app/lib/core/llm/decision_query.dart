/// Structured query parsed from natural language or quick intent chips.
class DecisionQuery {
  const DecisionQuery({
    this.rawText = '',
    this.maxPrice,
    this.flavors = const <String>[],
    this.categories = const <String>[],
    this.minDaysAgo,
    this.partySize,
    this.walkingMinutes,
    this.keywords = const <String>[],
    this.suggestedDirections = const <String>[],
    this.usedLocalFallback = false,
  });

  final String rawText;
  final int? maxPrice;
  final List<String> flavors;
  final List<String> categories;
  final int? minDaysAgo;
  final int? partySize;
  final int? walkingMinutes;
  final List<String> keywords;
  final List<String> suggestedDirections;
  final bool usedLocalFallback;

  bool get isEmpty =>
      rawText.trim().isEmpty &&
      maxPrice == null &&
      flavors.isEmpty &&
      categories.isEmpty &&
      minDaysAgo == null &&
      partySize == null &&
      walkingMinutes == null &&
      keywords.isEmpty;

  factory DecisionQuery.fromJson(
    Map<String, dynamic> json, {
    String rawText = '',
  }) {
    List<String> readList(String key) {
      final dynamic raw = json[key];
      if (raw is List) {
        return raw
            .map((dynamic e) => e.toString().trim())
            .where((String e) => e.isNotEmpty)
            .toList(growable: false);
      }
      return const <String>[];
    }

    int? readInt(String key) {
      final dynamic raw = json[key];
      if (raw is int) return raw;
      if (raw is num) return raw.round();
      if (raw is String) return int.tryParse(raw.trim());
      return null;
    }

    return DecisionQuery(
      rawText: rawText,
      maxPrice: readInt('maxPrice'),
      flavors: readList('flavors'),
      categories: readList('categories'),
      minDaysAgo: readInt('minDaysAgo'),
      partySize: readInt('partySize'),
      walkingMinutes: readInt('walkingMinutes'),
      keywords: readList('keywords'),
      suggestedDirections: readList('suggestedDirections'),
    );
  }

  DecisionQuery mergeWithChips(List<String> chips) {
    int? nextMaxPrice = maxPrice;
    int? nextMinDaysAgo = minDaysAgo;
    int? nextPartySize = partySize;
    int? nextWalkingMinutes = walkingMinutes;
    final Set<String> nextFlavors = <String>{...flavors};
    final Set<String> nextKeywords = <String>{...keywords};

    for (final String chip in chips) {
      switch (chip) {
        case '热乎':
          nextFlavors.add('热乎');
          nextKeywords.addAll(<String>['热', '汤', '煲', '锅']);
        case '不辣':
          nextFlavors.add('不辣');
        case '¥60内':
          nextMaxPrice = nextMaxPrice == null ? 60 : (nextMaxPrice < 60 ? nextMaxPrice : 60);
        case '2人':
          nextPartySize ??= 2;
        case '步行10分钟':
          nextWalkingMinutes ??= 10;
        case '30天+未去':
          nextMinDaysAgo = nextMinDaysAgo == null ? 30 : (nextMinDaysAgo > 30 ? nextMinDaysAgo : 30);
        default:
          nextKeywords.add(chip);
      }
    }

    return DecisionQuery(
      rawText: rawText,
      maxPrice: nextMaxPrice,
      flavors: nextFlavors.toList(growable: false),
      categories: categories,
      minDaysAgo: nextMinDaysAgo,
      partySize: nextPartySize,
      walkingMinutes: nextWalkingMinutes,
      keywords: nextKeywords.toList(growable: false),
      suggestedDirections: suggestedDirections,
      usedLocalFallback: usedLocalFallback,
    );
  }
}
