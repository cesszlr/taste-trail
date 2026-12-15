import '../../../core/database/shop_status.dart';
import '../../../core/llm/decision_query.dart';
import '../../library/domain/shop_aggregate.dart';

enum DecisionTier {
  tier1StrongRecall,
  tier2RelaxedRecall,
  tier3Wishlist,
  tier4ExternalFallback,
}

class DecisionCandidate {
  const DecisionCandidate({
    required this.aggregate,
    required this.tier,
    required this.score,
    this.reason = '',
  });

  final ShopAggregate aggregate;
  final DecisionTier tier;
  final double score;
  final String reason;
}

class DecisionResult {
  const DecisionResult({
    required this.candidates,
    required this.wishlistMatches,
    required this.tierUsed,
    required this.suggestedDirections,
  });

  final List<DecisionCandidate> candidates;
  final List<DecisionCandidate> wishlistMatches;
  final DecisionTier tierUsed;
  final List<String> suggestedDirections;

  bool get isZeroMatch =>
      candidates.isEmpty && wishlistMatches.isEmpty;
}

/// Pure Dart implementation of the 4-tier progressive fallback recommendation engine.
class DecisionEngine {
  const DecisionEngine._();

  static DecisionResult recommend({
    required List<ShopAggregate> allShops,
    required DecisionQuery query,
    String? collectionId,
    DateTime? now,
    int limit = 3,
  }) {
    final DateTime anchor = now ?? DateTime.now();

    // 0. Scope by collection and permanently filter out `avoided` shops.
    final List<ShopAggregate> scoped = allShops.where((ShopAggregate agg) {
      if (agg.shop.status == ShopStatus.avoided) return false;
      if (collectionId == null || collectionId.isEmpty) return true;
      return agg.collections.any((c) => c.id == collectionId);
    }).toList(growable: false);

    // 1. Tier 1: `mustRevisit` strictly matching query.
    final List<DecisionCandidate> tier1 = <DecisionCandidate>[];
    for (final ShopAggregate agg in scoped) {
      if (agg.shop.status != ShopStatus.mustRevisit) continue;
      final _MatchScore match = _evaluateMatch(
        agg: agg,
        query: query,
        anchor: anchor,
        budgetMultiplier: 1.0,
      );
      if (match.matched) {
        tier1.add(
          DecisionCandidate(
            aggregate: agg,
            tier: DecisionTier.tier1StrongRecall,
            score: match.score,
            reason: '必二刷 · ${agg.daysSinceAnchor(anchor)}天未去',
          ),
        );
      }
    }
    tier1.sort((a, b) => b.score.compareTo(a.score));

    // 2. Tier 2: Relax budget (+20%) on `mustRevisit`, or include `casual` shops.
    final Set<String> pickedIds =
        tier1.take(limit).map((c) => c.aggregate.shop.id).toSet();
    final List<DecisionCandidate> tier2 = <DecisionCandidate>[];

    if (tier1.length < limit) {
      for (final ShopAggregate agg in scoped) {
        if (pickedIds.contains(agg.shop.id)) continue;
        if (agg.shop.status != ShopStatus.mustRevisit &&
            agg.shop.status != ShopStatus.casual) {
          continue;
        }
        final _MatchScore match = _evaluateMatch(
          agg: agg,
          query: query,
          anchor: anchor,
          budgetMultiplier: 1.2,
          ignoreMinDays: true,
        );
        if (match.matched) {
          final bool budgetRelaxed = query.maxPrice != null &&
              agg.shop.price != null &&
              agg.shop.price! > query.maxPrice!;
          final String reason = switch ((agg.shop.status, budgetRelaxed)) {
            (ShopStatus.casual, true) => '弹性补充：顺路可吃 · 预算略高',
            (ShopStatus.casual, false) => '弹性补充：顺路可吃',
            (_, true) => '弹性补充：预算略高于 ¥${query.maxPrice} · 必二刷老店',
            _ => '弹性补充：放宽未去天数条件',
          };
          tier2.add(
            DecisionCandidate(
              aggregate: agg,
              tier: DecisionTier.tier2RelaxedRecall,
              score: match.score * 0.75,
              reason: reason,
            ),
          );
        }
      }
      tier2.sort((a, b) => b.score.compareTo(a.score));
    }

    final List<DecisionCandidate> combined = <DecisionCandidate>[
      ...tier1,
      ...tier2,
    ].take(limit).toList(growable: false);

    // 3. Tier 3: Wishlist supplement.
    final List<DecisionCandidate> wishlist = <DecisionCandidate>[];
    for (final ShopAggregate agg in scoped) {
      if (agg.shop.status != ShopStatus.wishlist) continue;
      final _MatchScore match = _evaluateMatch(
        agg: agg,
        query: query,
        anchor: anchor,
        budgetMultiplier: 1.2,
        ignoreMinDays: true,
      );
      if (match.matched) {
        wishlist.add(
          DecisionCandidate(
            aggregate: agg,
            tier: DecisionTier.tier3Wishlist,
            score: match.score,
            reason: '想吃清单补充',
          ),
        );
      }
    }
    wishlist.sort((a, b) => b.score.compareTo(a.score));

    // 4. Determine effective tier.
    final DecisionTier tierUsed;
    if (combined.isNotEmpty) {
      tierUsed = combined.any((c) => c.tier == DecisionTier.tier2RelaxedRecall)
          ? DecisionTier.tier2RelaxedRecall
          : DecisionTier.tier1StrongRecall;
    } else if (wishlist.isNotEmpty) {
      tierUsed = DecisionTier.tier3Wishlist;
    } else {
      tierUsed = DecisionTier.tier4ExternalFallback;
    }

    final List<String> directions = query.suggestedDirections.isNotEmpty
        ? query.suggestedDirections
        : <String>[
            if (query.categories.isNotEmpty) ...query.categories,
            if (query.keywords.isNotEmpty) ...query.keywords.take(2),
            if (query.categories.isEmpty && query.keywords.isEmpty) ...<String>[
              '热汤面馆',
              '社区老牌小馆',
            ],
          ];

    return DecisionResult(
      candidates: combined,
      wishlistMatches: wishlist,
      tierUsed: tierUsed,
      suggestedDirections: directions.take(3).toList(growable: false),
    );
  }

  static _MatchScore _evaluateMatch({
    required ShopAggregate agg,
    required DecisionQuery query,
    required DateTime anchor,
    required double budgetMultiplier,
    bool ignoreMinDays = false,
  }) {
    final int daysAgo = agg.daysSinceAnchor(anchor);

    if (query.maxPrice != null && agg.shop.price != null) {
      final double limit = query.maxPrice! * budgetMultiplier;
      if (agg.shop.price! > limit) {
        return const _MatchScore(matched: false, score: 0);
      }
    }

    if (!ignoreMinDays && query.minDaysAgo != null && agg.shop.status.isCheckedIn) {
      if (daysAgo < query.minDaysAgo!) {
        return const _MatchScore(matched: false, score: 0);
      }
    }

    final String corpus = <String>[
      agg.shop.name,
      agg.shop.category,
      agg.shop.area,
      agg.shop.note,
      ...agg.shop.tags,
      ...agg.shop.mustOrder,
    ].join(' ').toLowerCase();

    // Check explicit categories if supplied.
    if (query.categories.isNotEmpty) {
      final bool categoryHit = query.categories.any(
        (String cat) => corpus.contains(cat.toLowerCase()),
      );
      if (!categoryHit) {
        return const _MatchScore(matched: false, score: 0);
      }
    }

    // Check flavor constraints (e.g. "不辣" filters spicy川渝/湘菜 unless explicitly non-spicy).
    if (query.flavors.contains('不辣')) {
      final bool looksSpicy = (corpus.contains('川') ||
              corpus.contains('湘') ||
              corpus.contains('麻辣')) &&
          !corpus.contains('不辣');
      if (looksSpicy) {
        return const _MatchScore(matched: false, score: 0);
      }
    }

    double keywordWeight = 1.0;
    if (query.keywords.isNotEmpty) {
      final int hits = query.keywords
          .where((String kw) => corpus.contains(kw.toLowerCase()))
          .length;
      if (hits == 0 && query.categories.isEmpty) {
        return const _MatchScore(matched: false, score: 0);
      }
      keywordWeight += hits * 0.35;
    }

    final double decayScore = (daysAgo + 7).toDouble();
    return _MatchScore(matched: true, score: decayScore * keywordWeight);
  }
}

class _MatchScore {
  const _MatchScore({required this.matched, required this.score});

  final bool matched;
  final double score;
}
