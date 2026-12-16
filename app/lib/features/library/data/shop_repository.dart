import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/shop_status.dart';
import '../domain/shop_aggregate.dart';

class NewShopInput {
  const NewShopInput({
    required this.name,
    this.area = '',
    this.category = '其他',
    this.price,
    required this.status,
    required this.collectionIds,
    this.latitude,
    this.longitude,
    this.poiId,
    this.address,
    this.mustOrder = const <String>[],
    this.avoid = const <String>[],
    this.tags = const <String>[],
    this.note = '',
    this.photoUris = const <String>[],
  });

  final String name;
  final String area;
  final String category;
  final int? price;
  final ShopStatus status;
  final List<String> collectionIds;
  final double? latitude;
  final double? longitude;
  final String? poiId;
  final String? address;
  final List<String> mustOrder;
  final List<String> avoid;
  final List<String> tags;
  final String note;
  final List<String> photoUris;
}

/// Built-in personal collection ID that cannot be deleted.
const String kDefaultCollectionId = 'col-private';

abstract interface class ShopRepository {
  Stream<List<ShopAggregate>> watchAllShops();

  Stream<ShopAggregate?> watchShopById(String shopId);

  Stream<List<TasteCollection>> watchCollections();

  Future<String> createShop(NewShopInput input, {DateTime? now});

  Future<void> updateShop(
    String shopId,
    NewShopInput input, {
    DateTime? now,
  });

  Future<void> deleteShop(String shopId, {DateTime? now});

  Future<void> copyShopToCollections(
    String shopId,
    List<String> targetCollectionIds, {
    DateTime? now,
  });

  Future<ShopAggregate?> findDuplicateInCollections({
    required String name,
    String? poiId,
    required List<String> collectionIds,
  });

  Future<void> incrementCheckin(
    String shopId, {
    String? logNote,
    List<String> addedMustOrder = const <String>[],
    List<String> addedAvoid = const <String>[],
    DateTime? now,
  });

  Future<void> convertWishlistToVisited(
    String shopId, {
    required ShopStatus targetStatus,
    String? logNote,
    List<String> addedMustOrder = const <String>[],
    List<String> addedAvoid = const <String>[],
    DateTime? now,
  });

  Future<void> addDish(
    String shopId, {
    required String dishName,
    required bool isMustOrder,
  });

  Future<String> createCollection({
    required String name,
    required bool isWiki,
  });

  Future<void> updateCollection({
    required String collectionId,
    required String name,
    required bool isWiki,
    DateTime? now,
  });

  /// Soft-deletes a non-default collection and migrates any orphan shops
  /// (shops that belonged exclusively to this collection) into
  /// [kDefaultCollectionId]. Returns the number of migrated shops.
  Future<int> deleteCollection(
    String collectionId, {
    DateTime? now,
  });
}

class DriftShopRepository implements ShopRepository {
  DriftShopRepository(this._db, {Uuid? uuid}) : _uuid = uuid ?? const Uuid();

  final AppDatabase _db;
  final Uuid _uuid;

  @override
  Stream<List<ShopAggregate>> watchAllShops() {
    final SimpleSelectStatement<$ShopsTable, Shop> query = _db.select(_db.shops)
      ..where(($ShopsTable t) => t.deletedAt.isNull())
      ..orderBy(<OrderingTerm Function($ShopsTable)>[
        ($ShopsTable t) => OrderingTerm.desc(t.updatedAt),
      ]);

    return query.watch().asyncMap((List<Shop> shopRows) async {
      if (shopRows.isEmpty) return const <ShopAggregate>[];

      final List<Collection> allCols = await (_db.select(_db.collections)
            ..where(($CollectionsTable c) => c.deletedAt.isNull()))
          .get();
      final Map<String, TasteCollection> colMap = <String, TasteCollection>{
        for (final Collection c in allCols) c.id: TasteCollection.fromRow(c),
      };

      final List<ShopCollection> links = await (_db.select(_db.shopCollections)
            ..where(($ShopCollectionsTable sc) => sc.deletedAt.isNull()))
          .get();
      final List<CheckinLog> logs = await (_db.select(_db.checkinLogs)
            ..orderBy(<OrderingTerm Function($CheckinLogsTable)>[
              ($CheckinLogsTable l) => OrderingTerm.desc(l.visitedAt),
            ]))
          .get();
      final List<ShopPhoto> photos = await (_db.select(_db.shopPhotos)
            ..orderBy(<OrderingTerm Function($ShopPhotosTable)>[
              ($ShopPhotosTable p) => OrderingTerm.asc(p.sortOrder),
            ]))
          .get();

      return shopRows.map((Shop shop) {
        final List<TasteCollection> shopCols = links
            .where((ShopCollection sc) => sc.shopId == shop.id)
            .map((ShopCollection sc) => colMap[sc.collectionId])
            .whereType<TasteCollection>()
            .toList(growable: false);
        final List<CheckinLog> shopLogs = logs
            .where((CheckinLog l) => l.shopId == shop.id)
            .toList(growable: false);
        final List<ShopPhoto> shopPhotoList = photos
            .where((ShopPhoto p) => p.shopId == shop.id)
            .toList(growable: false);
        return ShopAggregate(
          shop: shop,
          collections: shopCols,
          logs: shopLogs,
          photos: shopPhotoList,
        );
      }).toList(growable: false);
    });
  }

  @override
  Stream<ShopAggregate?> watchShopById(String shopId) {
    return watchAllShops().map((List<ShopAggregate> items) {
      for (final ShopAggregate item in items) {
        if (item.shop.id == shopId) return item;
      }
      return null;
    });
  }

  @override
  Stream<List<TasteCollection>> watchCollections() {
    return (_db.select(_db.collections)
          ..where(($CollectionsTable c) => c.deletedAt.isNull())
          ..orderBy(<OrderingTerm Function($CollectionsTable)>[
            ($CollectionsTable c) => OrderingTerm.asc(c.createdAt),
          ]))
        .watch()
        .map(
          (List<Collection> rows) =>
              rows.map(TasteCollection.fromRow).toList(growable: false),
        );
  }

  @override
  Future<String> createShop(NewShopInput input, {DateTime? now}) async {
    final DateTime timestamp = now ?? DateTime.now();
    final String shopId = _uuid.v4();
    final bool checkedIn = input.status.isCheckedIn;
    final List<String> colIds = input.collectionIds.isEmpty
        ? const <String>['col-private']
        : input.collectionIds;

    await _db.transaction(() async {
      await _db.into(_db.shops).insert(
            ShopsCompanion.insert(
              id: shopId,
              name: input.name.trim(),
              area: Value<String>(input.area.trim()),
              category: Value<String>(input.category.trim()),
              price: Value<int?>(input.price),
              status: input.status,
              latitude: Value<double?>(input.latitude),
              longitude: Value<double?>(input.longitude),
              poiId: Value<String?>(input.poiId),
              address: Value<String?>(input.address),
              mustOrder: Value<List<String>>(input.mustOrder),
              avoid: Value<List<String>>(input.avoid),
              tags: Value<List<String>>(_normalizeTags(input.tags)),
              note: Value<String>(input.note.trim()),
              visits: Value<int>(checkedIn ? 1 : 0),
              lastVisitedAt: Value<DateTime?>(checkedIn ? timestamp : null),
              createdAt: timestamp,
              updatedAt: timestamp,
              updatedBy: const Value<String>('我 · 刚刚记录'),
            ),
          );

      for (final String colId in colIds) {
        await _db.into(_db.shopCollections).insert(
              ShopCollectionsCompanion.insert(
                shopId: shopId,
                collectionId: colId,
                updatedAt: timestamp,
                deletedAt: const Value<DateTime?>(null),
              ),
              mode: InsertMode.insertOrReplace,
            );
      }

      if (checkedIn) {
        await _db.into(_db.checkinLogs).insert(
              CheckinLogsCompanion.insert(
                id: _uuid.v4(),
                shopId: shopId,
                visitedAt: timestamp,
                note: Value<String>(
                  input.note.trim().isEmpty ? '首次打卡入库' : input.note.trim(),
                ),
                createdAt: timestamp,
              ),
            );
      }

      for (int i = 0; i < input.photoUris.length; i++) {
        await _db.into(_db.shopPhotos).insert(
              ShopPhotosCompanion.insert(
                id: _uuid.v4(),
                shopId: shopId,
                uri: input.photoUris[i],
                sortOrder: Value<int>(i),
                createdAt: timestamp,
              ),
            );
      }
    });

    return shopId;
  }

  @override
  Future<void> updateShop(
    String shopId,
    NewShopInput input, {
    DateTime? now,
  }) async {
    final DateTime timestamp = now ?? DateTime.now();
    final List<String> colIds = input.collectionIds.isEmpty
        ? const <String>['col-private']
        : input.collectionIds.toSet().toList(growable: false);

    await _db.transaction(() async {
      final Shop? existing = await (_db.select(_db.shops)
            ..where(($ShopsTable s) => s.id.equals(shopId)))
          .getSingleOrNull();
      if (existing == null || existing.deletedAt != null) return;

      final bool transitioningToCheckedIn =
          !existing.status.isCheckedIn && input.status.isCheckedIn;
      final int nextVisits =
          transitioningToCheckedIn && existing.visits == 0 ? 1 : existing.visits;
      final DateTime? nextLastVisited = transitioningToCheckedIn
          ? (existing.lastVisitedAt ?? timestamp)
          : existing.lastVisitedAt;

      await (_db.update(_db.shops)..where(($ShopsTable s) => s.id.equals(shopId)))
          .write(
        ShopsCompanion(
          name: Value<String>(input.name.trim()),
          area: Value<String>(input.area.trim()),
          category: Value<String>(input.category.trim()),
          price: Value<int?>(input.price),
          status: Value<ShopStatus>(input.status),
          latitude: Value<double?>(input.latitude),
          longitude: Value<double?>(input.longitude),
          poiId: Value<String?>(input.poiId),
          address: Value<String?>(input.address),
          mustOrder: Value<List<String>>(input.mustOrder),
          avoid: Value<List<String>>(input.avoid),
          tags: Value<List<String>>(_normalizeTags(input.tags)),
          note: Value<String>(input.note.trim()),
          visits: Value<int>(nextVisits),
          lastVisitedAt: Value<DateTime?>(nextLastVisited),
          updatedAt: Value<DateTime>(timestamp),
          updatedBy: const Value<String>('我 · 刚刚编辑'),
        ),
      );

      // Soft-delete existing links not in `colIds`, then upsert active links.
      await (_db.update(_db.shopCollections)
            ..where(($ShopCollectionsTable sc) => sc.shopId.equals(shopId)))
          .write(
        ShopCollectionsCompanion(
          updatedAt: Value<DateTime>(timestamp),
          deletedAt: Value<DateTime?>(timestamp),
        ),
      );
      for (final String colId in colIds) {
        await _db.into(_db.shopCollections).insert(
              ShopCollectionsCompanion.insert(
                shopId: shopId,
                collectionId: colId,
                updatedAt: timestamp,
                deletedAt: const Value<DateTime?>(null),
              ),
              mode: InsertMode.insertOrReplace,
            );
      }

      await (_db.delete(_db.shopPhotos)
            ..where(($ShopPhotosTable p) => p.shopId.equals(shopId)))
          .go();
      for (int i = 0; i < input.photoUris.length; i++) {
        await _db.into(_db.shopPhotos).insert(
              ShopPhotosCompanion.insert(
                id: _uuid.v4(),
                shopId: shopId,
                uri: input.photoUris[i],
                sortOrder: Value<int>(i),
                createdAt: timestamp,
              ),
            );
      }
    });
  }

  @override
  Future<void> deleteShop(String shopId, {DateTime? now}) async {
    final DateTime timestamp = now ?? DateTime.now();
    await (_db.update(_db.shops)..where(($ShopsTable s) => s.id.equals(shopId)))
        .write(
      ShopsCompanion(
        deletedAt: Value<DateTime?>(timestamp),
        updatedAt: Value<DateTime>(timestamp),
      ),
    );
  }

  @override
  Future<void> copyShopToCollections(
    String shopId,
    List<String> targetCollectionIds, {
    DateTime? now,
  }) async {
    if (targetCollectionIds.isEmpty) return;
    final DateTime timestamp = now ?? DateTime.now();

    await _db.transaction(() async {
      final Shop? existing = await (_db.select(_db.shops)
            ..where(($ShopsTable s) => s.id.equals(shopId)))
          .getSingleOrNull();
      if (existing == null || existing.deletedAt != null) return;

      for (final String colId in targetCollectionIds.toSet()) {
        await _db.into(_db.shopCollections).insert(
              ShopCollectionsCompanion.insert(
                shopId: shopId,
                collectionId: colId,
                updatedAt: timestamp,
                deletedAt: const Value<DateTime?>(null),
              ),
              mode: InsertMode.insertOrReplace,
            );
      }

      await (_db.update(_db.shops)..where(($ShopsTable s) => s.id.equals(shopId)))
          .write(
        ShopsCompanion(
          updatedAt: Value<DateTime>(timestamp),
        ),
      );
    });
  }

  @override
  Future<ShopAggregate?> findDuplicateInCollections({
    required String name,
    String? poiId,
    required List<String> collectionIds,
  }) async {
    final String cleanedName = name.trim().toLowerCase();
    final String? cleanedPoiId =
        (poiId == null || poiId.trim().isEmpty) ? null : poiId.trim();
    if (cleanedName.isEmpty && cleanedPoiId == null) return null;

    final Set<String> scopeCols = collectionIds.isEmpty
        ? <String>{'col-private'}
        : collectionIds.toSet();
    final List<ShopAggregate> all = await watchAllShops().first;
    for (final ShopAggregate agg in all) {
      final bool inTargetCollection = agg.collections.any(
        (TasteCollection col) => scopeCols.contains(col.id),
      );
      if (!inTargetCollection) continue;

      final bool poiMatched = cleanedPoiId != null &&
          agg.shop.poiId != null &&
          agg.shop.poiId!.trim() == cleanedPoiId;
      final bool nameMatched =
          cleanedName.isNotEmpty &&
          agg.shop.name.trim().toLowerCase() == cleanedName;
      if (poiMatched || nameMatched) {
        return agg;
      }
    }
    return null;
  }

  @override
  Future<void> incrementCheckin(
    String shopId, {
    String? logNote,
    List<String> addedMustOrder = const <String>[],
    List<String> addedAvoid = const <String>[],
    DateTime? now,
  }) async {
    final DateTime timestamp = now ?? DateTime.now();
    await _db.transaction(() async {
      final Shop? existing = await (_db.select(_db.shops)
            ..where(($ShopsTable s) => s.id.equals(shopId)))
          .getSingleOrNull();
      if (existing == null) return;

      final List<String> nextMust = _mergeUnique(existing.mustOrder, addedMustOrder);
      final List<String> nextAvoid = _mergeUnique(existing.avoid, addedAvoid);

      await (_db.update(_db.shops)..where(($ShopsTable s) => s.id.equals(shopId)))
          .write(
        ShopsCompanion(
          mustOrder: Value<List<String>>(nextMust),
          avoid: Value<List<String>>(nextAvoid),
          visits: Value<int>(existing.visits + 1),
          lastVisitedAt: Value<DateTime?>(timestamp),
          updatedAt: Value<DateTime>(timestamp),
          updatedBy: const Value<String>('我 · 刚刚再打卡'),
        ),
      );

      await _db.into(_db.checkinLogs).insert(
            CheckinLogsCompanion.insert(
              id: _uuid.v4(),
              shopId: shopId,
              visitedAt: timestamp,
              note: Value<String>(
                (logNote == null || logNote.trim().isEmpty)
                    ? '再打卡 +1，记忆衰减刻度已重置'
                    : logNote.trim(),
              ),
              createdAt: timestamp,
            ),
          );
    });
  }

  @override
  Future<void> convertWishlistToVisited(
    String shopId, {
    required ShopStatus targetStatus,
    String? logNote,
    List<String> addedMustOrder = const <String>[],
    List<String> addedAvoid = const <String>[],
    DateTime? now,
  }) async {
    final DateTime timestamp = now ?? DateTime.now();
    await _db.transaction(() async {
      final Shop? existing = await (_db.select(_db.shops)
            ..where(($ShopsTable s) => s.id.equals(shopId)))
          .getSingleOrNull();
      if (existing == null) return;

      final List<String> nextMust = _mergeUnique(existing.mustOrder, addedMustOrder);
      final List<String> nextAvoid = _mergeUnique(existing.avoid, addedAvoid);

      await (_db.update(_db.shops)..where(($ShopsTable s) => s.id.equals(shopId)))
          .write(
        ShopsCompanion(
          status: Value<ShopStatus>(targetStatus),
          mustOrder: Value<List<String>>(nextMust),
          avoid: Value<List<String>>(nextAvoid),
          visits: Value<int>(existing.visits == 0 ? 1 : existing.visits + 1),
          lastVisitedAt: Value<DateTime?>(timestamp),
          updatedAt: Value<DateTime>(timestamp),
          updatedBy: const Value<String>('我 · 打卡转正'),
        ),
      );

      await _db.into(_db.checkinLogs).insert(
            CheckinLogsCompanion.insert(
              id: _uuid.v4(),
              shopId: shopId,
              visitedAt: timestamp,
              note: Value<String>(
                (logNote == null || logNote.trim().isEmpty)
                    ? '从想吃清单打卡转正为「${targetStatus.label}」'
                    : logNote.trim(),
              ),
              createdAt: timestamp,
            ),
          );
    });
  }

  static List<String> _mergeUnique(List<String> base, List<String> additions) {
    if (additions.isEmpty) return base;
    final Set<String> seen = <String>{...base};
    final List<String> result = <String>[...base];
    for (final String item in additions) {
      final String cleaned = item.trim();
      if (cleaned.isNotEmpty && seen.add(cleaned)) {
        result.add(cleaned);
      }
    }
    return result;
  }

  @override
  Future<void> addDish(
    String shopId, {
    required String dishName,
    required bool isMustOrder,
  }) async {
    final String cleaned = dishName.trim();
    if (cleaned.isEmpty) return;
    final DateTime timestamp = DateTime.now();

    await _db.transaction(() async {
      final Shop? existing = await (_db.select(_db.shops)
            ..where(($ShopsTable s) => s.id.equals(shopId)))
          .getSingleOrNull();
      if (existing == null) return;

      final List<String> updatedMust = isMustOrder
          ? <String>{...existing.mustOrder, cleaned}.toList(growable: false)
          : existing.mustOrder;
      final List<String> updatedAvoid = !isMustOrder
          ? <String>{...existing.avoid, cleaned}.toList(growable: false)
          : existing.avoid;

      await (_db.update(_db.shops)..where(($ShopsTable s) => s.id.equals(shopId)))
          .write(
        ShopsCompanion(
          mustOrder: Value<List<String>>(updatedMust),
          avoid: Value<List<String>>(updatedAvoid),
          updatedAt: Value<DateTime>(timestamp),
          updatedBy: Value<String>('我 · 增补${isMustOrder ? '必点菜' : '避雷菜'}'),
        ),
      );
    });
  }

  @override
  Future<String> createCollection({
    required String name,
    required bool isWiki,
  }) async {
    final DateTime timestamp = DateTime.now();
    final String id = 'col-${_uuid.v4().substring(0, 8)}';
    final String? code =
        isWiki ? 'TT-${_uuid.v4().substring(0, 6).toUpperCase()}' : null;

    await _db.into(_db.collections).insert(
          CollectionsCompanion.insert(
            id: id,
            name: name.trim(),
            isWiki: Value<bool>(isWiki),
            inviteCode: Value<String?>(code),
            members: const Value<List<String>>(<String>['我']),
            createdAt: timestamp,
            updatedAt: timestamp,
          ),
        );
    return id;
  }

  @override
  Future<void> updateCollection({
    required String collectionId,
    required String name,
    required bool isWiki,
    DateTime? now,
  }) async {
    final String cleaned = name.trim();
    if (cleaned.isEmpty) return;
    final DateTime timestamp = now ?? DateTime.now();

    final bool updated = await _db.transaction(() async {
      final Collection? existing = await (_db.select(_db.collections)
            ..where(
              ($CollectionsTable c) =>
                  c.id.equals(collectionId) & c.deletedAt.isNull(),
            ))
          .getSingleOrNull();
      if (existing == null) return false;

      final bool effectiveIsShared =
          collectionId == kDefaultCollectionId ? false : isWiki;
      final String? inviteCode = effectiveIsShared
          ? ((existing.inviteCode != null && existing.inviteCode!.isNotEmpty)
              ? existing.inviteCode
              : 'TT-${_uuid.v4().substring(0, 6).toUpperCase()}')
          : null;

      await (_db.update(_db.collections)
            ..where(($CollectionsTable c) => c.id.equals(collectionId)))
          .write(
        CollectionsCompanion(
          name: Value<String>(cleaned),
          isWiki: Value<bool>(effectiveIsShared),
          inviteCode: Value<String?>(inviteCode),
          updatedAt: Value<DateTime>(timestamp),
        ),
      );
      return true;
    });

    if (updated) {
      _db.markTablesUpdated(<TableInfo<Table, Object?>>{_db.shops});
    }
  }

  @override
  Future<int> deleteCollection(
    String collectionId, {
    DateTime? now,
  }) async {
    if (collectionId == kDefaultCollectionId) {
      throw StateError('默认集合不可删除');
    }

    final DateTime timestamp = now ?? DateTime.now();

    final int migratedCount = await _db.transaction(() async {
      final Collection? existing = await (_db.select(_db.collections)
            ..where(
              ($CollectionsTable c) =>
                  c.id.equals(collectionId) & c.deletedAt.isNull(),
            ))
          .getSingleOrNull();
      if (existing == null) return -1;

      await _db.ensureDefaultCollection(now: timestamp);

      final List<ShopCollection> targetLinks =
          await (_db.select(_db.shopCollections)
                ..where(
                  ($ShopCollectionsTable sc) =>
                      sc.collectionId.equals(collectionId) &
                      sc.deletedAt.isNull(),
                ))
              .get();
      final Set<String> affectedShopIds = targetLinks
          .map((ShopCollection link) => link.shopId)
          .toSet();

      await (_db.update(_db.shopCollections)
            ..where(
              ($ShopCollectionsTable sc) =>
                  sc.collectionId.equals(collectionId) & sc.deletedAt.isNull(),
            ))
          .write(
        ShopCollectionsCompanion(
          deletedAt: Value<DateTime?>(timestamp),
          updatedAt: Value<DateTime>(timestamp),
        ),
      );

      await (_db.update(_db.collections)
            ..where(($CollectionsTable c) => c.id.equals(collectionId)))
          .write(
        CollectionsCompanion(
          deletedAt: Value<DateTime?>(timestamp),
          updatedAt: Value<DateTime>(timestamp),
        ),
      );

      if (affectedShopIds.isEmpty) return 0;

      final Set<String> activeCollectionIds =
          (await (_db.select(_db.collections)
                    ..where(($CollectionsTable c) => c.deletedAt.isNull()))
                  .get())
              .map((Collection c) => c.id)
              .toSet();

      int migrated = 0;
      for (final String shopId in affectedShopIds) {
        final List<ShopCollection> remainingLinks =
            await (_db.select(_db.shopCollections)
                  ..where(
                    ($ShopCollectionsTable sc) =>
                        sc.shopId.equals(shopId) & sc.deletedAt.isNull(),
                  ))
                .get();
        final bool stillInActiveCollection = remainingLinks.any(
          (ShopCollection link) =>
              activeCollectionIds.contains(link.collectionId),
        );
        if (!stillInActiveCollection) {
          await _db.into(_db.shopCollections).insert(
                ShopCollectionsCompanion.insert(
                  shopId: shopId,
                  collectionId: kDefaultCollectionId,
                  updatedAt: timestamp,
                  deletedAt: const Value<DateTime?>(null),
                ),
                mode: InsertMode.insertOrReplace,
              );
          migrated++;
        }
      }
      return migrated;
    });

    if (migratedCount < 0) return 0;

    _db.markTablesUpdated(<TableInfo<Table, Object?>>{_db.shops});
    return migratedCount;
  }

  List<String> _normalizeTags(List<String> raw) {
    final List<String> result = <String>[];
    for (final String item in raw) {
      final String trimmed = item.trim();
      if (trimmed.isNotEmpty && !result.contains(trimmed)) {
        result.add(trimmed);
      }
    }
    return result;
  }
}
