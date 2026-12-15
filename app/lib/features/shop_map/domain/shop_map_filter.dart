import 'package:flutter/foundation.dart';

import '../../../core/database/shop_status.dart';
import '../../../core/lbs/geo_models.dart';
import '../../library/domain/shop_aggregate.dart';

/// Optional arguments passed from `LibraryScreen` when pushing `/map`.
@immutable
class ShopMapInitialArgs {
  const ShopMapInitialArgs({
    this.collectionId = 'all',
    this.statusFilter,
    this.searchQuery = '',
    this.initialShopId,
  });

  final String collectionId;
  final ShopStatus? statusFilter;
  final String searchQuery;
  final String? initialShopId;
}

/// Partitioned result of filtering shops for the map view.
@immutable
class ShopMapFilterResult {
  const ShopMapFilterResult({
    required this.mappedShops,
    required this.unmappedShops,
    required this.distanceByShopId,
  });

  final List<ShopAggregate> mappedShops;
  final List<ShopAggregate> unmappedShops;
  final Map<String, double> distanceByShopId;

  List<GcjPoint> collectBoundPoints({GcjPoint? userLocation}) {
    final List<GcjPoint> points = <GcjPoint>[];
    for (final ShopAggregate agg in mappedShops) {
      final GcjPoint? pt = shopPointOf(agg);
      if (pt != null) points.add(pt);
    }
    if (userLocation != null) {
      points.add(userLocation);
    }
    return points;
  }

  String? distanceLabelFor(String shopId) {
    final double? meters = distanceByShopId[shopId];
    if (meters == null) return null;
    return formatDistanceMeters(meters);
  }
}

/// Validates and extracts a usable GCJ-02 point from a shop record.
GcjPoint? shopPointOf(ShopAggregate agg) {
  final double? lat = agg.shop.latitude;
  final double? lng = agg.shop.longitude;
  if (lat == null || lng == null) return null;
  if (!lat.isFinite || !lng.isFinite) return null;
  if (lat == 0 && lng == 0) return null;
  if (lat < -90 || lat > 90 || lng < -180 || lng > 180) return null;
  return GcjPoint(lat, lng);
}

/// Formats straight-line distance in meters for compact monospace metadata rows.
String formatDistanceMeters(double meters) {
  if (meters < 1000) {
    return '${meters.round()}m';
  }
  final double km = meters / 1000.0;
  return km >= 10 ? '${km.round()}km' : '${km.toStringAsFixed(1)}km';
}

/// Pure domain filter for the map screen:
/// - Applies collection, status, and keyword filters.
/// - Hides `ShopStatus.avoided` by default when `statusFilter == null` ("全部").
/// - Splits results into mapped (valid GCJ-02 coordinates) vs. unmapped shops.
/// - Sorts mapped shops by distance from `userLocation` when available.
ShopMapFilterResult filterShopsForMap(
  List<ShopAggregate> allShops, {
  String collectionId = 'all',
  ShopStatus? statusFilter,
  String searchQuery = '',
  GcjPoint? userLocation,
}) {
  final String q = searchQuery.trim().toLowerCase();
  final List<ShopAggregate> mapped = <ShopAggregate>[];
  final List<ShopAggregate> unmapped = <ShopAggregate>[];
  final Map<String, double> distances = <String, double>{};

  for (final ShopAggregate agg in allShops) {
    final bool okCollection = collectionId == 'all' ||
        agg.collections.any((TasteCollection col) => col.id == collectionId);
    if (!okCollection) continue;

    final bool okStatus = statusFilter == null
        ? agg.shop.status != ShopStatus.avoided
        : agg.shop.status == statusFilter;
    if (!okStatus) continue;

    if (q.isNotEmpty) {
      final shop = agg.shop;
      final bool matched = shop.name.toLowerCase().contains(q) ||
          shop.area.toLowerCase().contains(q) ||
          shop.category.toLowerCase().contains(q) ||
          shop.note.toLowerCase().contains(q) ||
          shop.tags.any((String t) => t.toLowerCase().contains(q)) ||
          shop.mustOrder.any((String d) => d.toLowerCase().contains(q));
      if (!matched) continue;
    }

    final GcjPoint? pt = shopPointOf(agg);
    if (pt == null) {
      unmapped.add(agg);
    } else {
      mapped.add(agg);
      if (userLocation != null) {
        distances[agg.shop.id] = CoordTransform.distanceMeters(userLocation, pt);
      }
    }
  }

  if (userLocation != null) {
    mapped.sort((ShopAggregate a, ShopAggregate b) {
      final double da = distances[a.shop.id] ?? double.infinity;
      final double db = distances[b.shop.id] ?? double.infinity;
      final int cmp = da.compareTo(db);
      if (cmp != 0) return cmp;
      return b.shop.updatedAt.compareTo(a.shop.updatedAt);
    });
  } else {
    mapped.sort(
      (ShopAggregate a, ShopAggregate b) =>
          b.shop.updatedAt.compareTo(a.shop.updatedAt),
    );
  }

  return ShopMapFilterResult(
    mappedShops: mapped,
    unmappedShops: unmapped,
    distanceByShopId: distances,
  );
}
