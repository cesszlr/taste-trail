import 'package:flutter_test/flutter_test.dart';
import 'package:taste_trail/core/database/app_database.dart';
import 'package:taste_trail/core/database/shop_status.dart';
import 'package:taste_trail/core/lbs/geo_models.dart';
import 'package:taste_trail/features/library/domain/shop_aggregate.dart';
import 'package:taste_trail/features/shop_map/domain/shop_map_filter.dart';

ShopAggregate _makeAgg({
  required String id,
  required String name,
  required ShopStatus status,
  double? lat,
  double? lng,
  String collectionId = 'c_private',
  DateTime? updatedAt,
}) {
  final DateTime now = updatedAt ?? DateTime(2026, 12, 10);
  return ShopAggregate(
    shop: Shop(
      id: id,
      name: name,
      area: '三里屯',
      category: '粤菜',
      price: 88,
      status: status,
      latitude: lat,
      longitude: lng,
      coordSystem: 'GCJ-02',
      mustOrder: const <String>['招牌牛腩煲'],
      avoid: const <String>[],
      tags: const <String>['热乎'],
      note: '汤底浓郁',
      visits: 2,
      lastVisitedAt: now,
      createdAt: now,
      updatedAt: now,
      updatedBy: '我',
      syncStatus: 'local',
    ),
    collections: <TasteCollection>[
      TasteCollection(
        id: collectionId,
        name: '我的私藏',
        isWiki: false,
        members: const <String>['我'],
      ),
    ],
    logs: const <CheckinLog>[],
    photos: const <ShopPhoto>[],
  );
}

void main() {
  group('filterShopsForMap', () {
    final List<ShopAggregate> sampleShops = <ShopAggregate>[
      _makeAgg(
        id: 's_near',
        name: '近处牛腩煲',
        status: ShopStatus.mustRevisit,
        lat: 39.9360,
        lng: 116.4540,
      ),
      _makeAgg(
        id: 's_far',
        name: '远处拉面',
        status: ShopStatus.casual,
        lat: 39.9500,
        lng: 116.4700,
      ),
      _makeAgg(
        id: 's_wish',
        name: '想去甜品店',
        status: ShopStatus.wishlist,
        lat: 39.9380,
        lng: 116.4560,
      ),
      _makeAgg(
        id: 's_avoided',
        name: '踩雷烤鱼',
        status: ShopStatus.avoided,
        lat: 39.9370,
        lng: 116.4550,
      ),
      _makeAgg(
        id: 's_unmapped',
        name: '无坐标巷子摊',
        status: ShopStatus.mustRevisit,
      ),
    ];

    test('hides avoided shops by default when statusFilter is null', () {
      final ShopMapFilterResult result = filterShopsForMap(sampleShops);

      expect(
        result.mappedShops.map((ShopAggregate s) => s.shop.id),
        containsAll(<String>['s_near', 's_far', 's_wish']),
      );
      expect(
        result.mappedShops.any((ShopAggregate s) => s.shop.id == 's_avoided'),
        isFalse,
      );
      expect(result.unmappedShops.length, 1);
      expect(result.unmappedShops.first.shop.id, 's_unmapped');
    });

    test('shows avoided shops when statusFilter is ShopStatus.avoided', () {
      final ShopMapFilterResult result = filterShopsForMap(
        sampleShops,
        statusFilter: ShopStatus.avoided,
      );

      expect(result.mappedShops.length, 1);
      expect(result.mappedShops.first.shop.id, 's_avoided');
      expect(result.unmappedShops, isEmpty);
    });

    test('sorts mapped shops by distance when userLocation is provided', () {
      const GcjPoint userPos = GcjPoint(39.9355, 116.4535);
      final ShopMapFilterResult result = filterShopsForMap(
        sampleShops,
        userLocation: userPos,
      );

      expect(
        result.mappedShops.map((ShopAggregate s) => s.shop.id).toList(),
        <String>['s_near', 's_wish', 's_far'],
      );
      expect(result.distanceLabelFor('s_near'), isNotNull);
      expect(result.distanceLabelFor('s_near'), endsWith('m'));
      expect(result.distanceLabelFor('s_far'), endsWith('km'));
    });

    test('formats distances cleanly across meter and kilometer ranges', () {
      expect(formatDistanceMeters(85.2), '85m');
      expect(formatDistanceMeters(999.4), '999m');
      expect(formatDistanceMeters(1460), '1.5km');
      expect(formatDistanceMeters(12600), '13km');
    });
  });
}
