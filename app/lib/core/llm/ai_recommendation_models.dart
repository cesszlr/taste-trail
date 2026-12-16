import '../../features/library/domain/shop_aggregate.dart';

enum AiRecommendErrorType {
  notConfigured,
  network,
  auth,
  rateLimit,
  badResponse,
  unknown,
}

class AiRecommendException implements Exception {
  const AiRecommendException(this.type, this.message);

  final AiRecommendErrorType type;
  final String message;

  @override
  String toString() => message;
}

class AiRecommendationRequest {
  const AiRecommendationRequest({
    required this.allShops,
    this.collectionId,
    this.collectionName = '全部集合',
    this.userInput = '',
    this.selectedTags = const <String>[],
    this.excludeShopIds = const <String>{},
    this.now,
    this.limit = 3,
    this.maxPromptShops = 150,
  });

  final List<ShopAggregate> allShops;
  final String? collectionId;
  final String collectionName;
  final String userInput;
  final List<String> selectedTags;
  final Set<String> excludeShopIds;
  final DateTime? now;
  final int limit;
  final int maxPromptShops;
}

class AiRecommendedPick {
  const AiRecommendedPick({
    required this.aggregate,
    required this.roleLabel,
    required this.reason,
  });

  final ShopAggregate aggregate;
  final String roleLabel;
  final String reason;
}

class AiRecommendationResult {
  const AiRecommendationResult({
    required this.picks,
    required this.summary,
    this.suggestedDirections = const <String>[],
    this.eligibleShopCount = 0,
  });

  final List<AiRecommendedPick> picks;
  final String summary;
  final List<String> suggestedDirections;
  final int eligibleShopCount;

  bool get isZeroMatch => picks.isEmpty;
}
