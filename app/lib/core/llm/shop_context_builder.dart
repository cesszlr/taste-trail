import 'dart:math';

import '../../features/library/domain/shop_aggregate.dart';
import '../database/shop_status.dart';

class IndexedShopEntry {
  const IndexedShopEntry({
    required this.index,
    required this.aggregate,
    required this.line,
  });

  final int index;
  final ShopAggregate aggregate;
  final String line;
}

class BuiltShopContext {
  const BuiltShopContext({
    required this.entries,
    required this.totalEligible,
    required this.indexMap,
    required this.promptText,
  });

  final List<IndexedShopEntry> entries;
  final int totalEligible;
  final Map<int, ShopAggregate> indexMap;
  final String promptText;

  bool get isEmpty => entries.isEmpty;
}

/// Builds a compact, weighted-shuffled shop index for single-shot LLM recommendation.
class ShopContextBuilder {
  const ShopContextBuilder._();

  static BuiltShopContext build({
    required List<ShopAggregate> allShops,
    String? collectionId,
    Set<String> excludeShopIds = const <String>{},
    DateTime? now,
    int maxShops = 150,
    Random? random,
  }) {
    final DateTime anchor = now ?? DateTime.now();
    final Random rng = random ?? Random();

    // 1. Scope by collection and enforce hard data boundary: never send
    // `triedOnce` (止于一刷) or `avoided` (不再去) shops for proactive recommendation.
    final List<ShopAggregate> eligible = allShops.where((ShopAggregate agg) {
      if (!agg.shop.status.isRecommendable) return false;
      if (collectionId == null || collectionId.isEmpty) return true;
      return agg.collections.any((c) => c.id == collectionId);
    }).toList(growable: false);

    if (eligible.isEmpty) {
      return const BuiltShopContext(
        entries: <IndexedShopEntry>[],
        totalEligible: 0,
        indexMap: <int, ShopAggregate>{},
        promptText: '',
      );
    }

    // 2. Weighted random shuffle: priority x recency decay x random jitter.
    final List<({ShopAggregate agg, double weight})> scored = eligible
        .map((ShopAggregate agg) {
          final double statusWeight = switch (agg.shop.status) {
            ShopStatus.mustRevisit => 3.0,
            ShopStatus.casual => 1.6,
            ShopStatus.wishlist => 1.2,
            ShopStatus.triedOnce => 0.0,
            ShopStatus.avoided => 0.0,
          };

          final int daysAgo = agg.daysSinceAnchor(anchor);
          final double recencyWeight = agg.shop.status.isCheckedIn
              ? 1.0 + log(daysAgo + 1) * 0.45
              : 1.0 + log(daysAgo + 1) * 0.15;

          final double excludeFactor =
              excludeShopIds.contains(agg.shop.id) ? 0.12 : 1.0;

          final double jitter = 0.55 + rng.nextDouble() * 0.90;

          return (
            agg: agg,
            weight: statusWeight * recencyWeight * excludeFactor * jitter,
          );
        })
        .toList(growable: false)
      ..sort((a, b) => b.weight.compareTo(a.weight));

    final Iterable<ShopAggregate> selected =
        scored.take(maxShops).map((e) => e.agg);

    // 3. Assign short 1-based indexes (#1..#N) and serialize compact single-line summaries.
    final List<IndexedShopEntry> entries = <IndexedShopEntry>[];
    final Map<int, ShopAggregate> indexMap = <int, ShopAggregate>{};
    final StringBuffer buffer = StringBuffer();

    int idx = 1;
    for (final ShopAggregate agg in selected) {
      final bool recentlyShown = excludeShopIds.contains(agg.shop.id);
      final String line = _formatShopLine(
        index: idx,
        agg: agg,
        anchor: anchor,
        recentlyShown: recentlyShown,
      );
      entries.add(IndexedShopEntry(index: idx, aggregate: agg, line: line));
      indexMap[idx] = agg;
      buffer.writeln(line);
      idx++;
    }

    return BuiltShopContext(
      entries: entries,
      totalEligible: eligible.length,
      indexMap: indexMap,
      promptText: buffer.toString().trimRight(),
    );
  }

  static String _formatShopLine({
    required int index,
    required ShopAggregate agg,
    required DateTime anchor,
    required bool recentlyShown,
  }) {
    final int daysAgo = agg.daysSinceAnchor(anchor);
    final String statusLabel = agg.shop.status.label;
    final String recencyText = agg.shop.status.isCheckedIn
        ? (daysAgo == 0
            ? '今天刚去(${agg.shop.visits}次)'
            : '$daysAgo天未去(${agg.shop.visits}次)')
        : '种草$daysAgo天';

    final List<String> parts = <String>[
      '#$index',
      _sanitize(agg.shop.name, maxLen: 24),
      if (agg.shop.category.trim().isNotEmpty)
        _sanitize(agg.shop.category, maxLen: 14),
      if (agg.shop.area.trim().isNotEmpty) _sanitize(agg.shop.area, maxLen: 14),
      if (agg.shop.price != null) '¥${agg.shop.price}',
      statusLabel,
      recencyText,
      if (agg.shop.tags.isNotEmpty)
        '标签:${agg.shop.tags.take(5).map((String t) => _sanitize(t, maxLen: 10)).join(',')}',
      if (agg.shop.mustOrder.isNotEmpty)
        '必点:${agg.shop.mustOrder.take(3).map((String d) => _sanitize(d, maxLen: 12)).join(',')}',
      if (agg.shop.note.trim().isNotEmpty)
        '短评:${_sanitize(agg.shop.note, maxLen: 45)}',
      if (recentlyShown) '[本轮已推]',
    ];
    return parts.join(' | ');
  }

  static String _sanitize(String raw, {required int maxLen}) {
    final String cleaned = raw
        .replaceAll(RegExp(r'[\r\n|]+'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (cleaned.length <= maxLen) return cleaned;
    return '${cleaned.substring(0, maxLen)}…';
  }
}
