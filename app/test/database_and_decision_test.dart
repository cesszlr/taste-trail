import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taste_trail/core/database/app_database.dart';
import 'package:taste_trail/core/database/shop_status.dart';
import 'package:taste_trail/core/lbs/geo_models.dart';
import 'package:taste_trail/core/llm/decision_query.dart';
import 'package:taste_trail/core/llm/llm_intent_parser.dart';
import 'package:taste_trail/core/llm/local_rule_intent_parser.dart';
import 'package:taste_trail/features/decide/domain/decision_engine.dart';
import 'package:taste_trail/features/library/data/shop_repository.dart';
import 'package:taste_trail/features/library/domain/shop_aggregate.dart';

void main() {
  group('Drift database & repository', () {
    late AppDatabase db;
    late DriftShopRepository repo;
    final DateTime anchor = DateTime(2026, 12, 14, 12);

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      await db.seedIfEmpty(now: anchor);
      repo = DriftShopRepository(db);
    });

    tearDown(() async {
      await db.close();
    });

    test('seeds initial collections and 6 prototype shops', () async {
      final List<ShopAggregate> shops = await repo.watchAllShops().first;
      final List<TasteCollection> cols = await repo.watchCollections().first;
      expect(cols.length, 3);
      expect(shops.length, 6);
      expect(
        shops.any((ShopAggregate s) => s.shop.name == '阿婆老灶牛腩煲'),
        isTrue,
      );
    });

    test('incrementCheckin increments visits and resets decay anchor', () async {
      await repo.incrementCheckin(
        'shop-brisket',
        logNote: '冬夜再刷',
        now: anchor,
      );
      final ShopAggregate? updated =
          await repo.watchShopById('shop-brisket').first;
      expect(updated, isNotNull);
      expect(updated!.shop.visits, 4);
      expect(updated.daysSinceAnchor(anchor), 0);
      expect(updated.logs.first.note, '冬夜再刷');
    });

    test('convertWishlistToVisited transitions wishlist to mustRevisit', () async {
      await repo.convertWishlistToVisited(
        'shop-nanmen',
        targetStatus: ShopStatus.mustRevisit,
        now: anchor,
      );
      final ShopAggregate? converted =
          await repo.watchShopById('shop-nanmen').first;
      expect(converted, isNotNull);
      expect(converted!.shop.status, ShopStatus.mustRevisit);
      expect(converted.shop.visits, 1);
      expect(converted.logs.length, 1);
    });

    test('createShop and addDish persist GCJ-02 coordinates and dishes', () async {
      final String id = await repo.createShop(
        const NewShopInput(
          name: '复兴面馆',
          area: '襄阳南路',
          category: '本帮面馆',
          price: 38,
          status: ShopStatus.mustRevisit,
          collectionIds: <String>['col-private'],
          latitude: 31.213,
          longitude: 121.455,
          poiId: 'B00155FAKE',
          mustOrder: <String>['大排拌面'],
          tags: <String>['热乎', ' 一人食 ', '热乎'],
        ),
        now: anchor,
      );
      await repo.addDish(id, dishName: '辣肉浇头', isMustOrder: true);
      final ShopAggregate? saved = await repo.watchShopById(id).first;
      expect(saved, isNotNull);
      expect(saved!.shop.coordSystem, 'GCJ-02');
      expect(saved.shop.poiId, 'B00155FAKE');
      expect(saved.shop.mustOrder, containsAll(<String>['大排拌面', '辣肉浇头']));
      expect(saved.shop.tags, <String>['热乎', '一人食']);
    });

    test('updateShop, copyShopToCollections, findDuplicate and deleteShop work',
        () async {
      await repo.updateShop(
        'shop-nanmen',
        const NewShopInput(
          name: '南门小馆（新址）',
          area: '永康路',
          category: '本帮菜',
          price: 78,
          status: ShopStatus.mustRevisit,
          collectionIds: <String>['col-private', 'col-weekend'],
          mustOrder: <String>['响油鳝丝', '红烧肉'],
          avoid: <String>['清炒时蔬'],
          note: '转正后升级必二刷',
          photoUris: <String>['assets/seed/brisket.jpg'],
        ),
        now: anchor,
      );

      final ShopAggregate? updated =
          await repo.watchShopById('shop-nanmen').first;
      expect(updated, isNotNull);
      expect(updated!.shop.name, '南门小馆（新址）');
      expect(updated.shop.visits, 1);
      expect(updated.collections.length, 2);
      expect(updated.photos.length, 1);

      await repo.copyShopToCollections('shop-nanmen', <String>['col-lunch']);
      final ShopAggregate? copied =
          await repo.watchShopById('shop-nanmen').first;
      expect(copied!.collections.map((c) => c.id), contains('col-lunch'));

      final ShopAggregate? dupHit = await repo.findDuplicateInCollections(
        name: '南门小馆（新址）',
        collectionIds: const <String>['col-lunch'],
      );
      expect(dupHit?.shop.id, 'shop-nanmen');

      final ShopAggregate? dupMiss = await repo.findDuplicateInCollections(
        name: '不存在的店',
        collectionIds: const <String>['col-lunch'],
      );
      expect(dupMiss, isNull);

      await repo.deleteShop('shop-nanmen', now: anchor);
      final ShopAggregate? deleted =
          await repo.watchShopById('shop-nanmen').first;
      expect(deleted, isNull);
    });

    test('incrementCheckin merges addedMustOrder and addedAvoid', () async {
      await repo.incrementCheckin(
        'shop-brisket',
        logNote: '新增菜品测评',
        addedMustOrder: const <String>['萝卜牛杂', '柱侯萝卜牛腩煲'],
        addedAvoid: const <String>['冻柠茶'],
        now: anchor,
      );
      final ShopAggregate? updated =
          await repo.watchShopById('shop-brisket').first;
      expect(updated, isNotNull);
      expect(updated!.shop.mustOrder, contains('萝卜牛杂'));
      expect(
        updated.shop.mustOrder.where((String d) => d == '柱侯萝卜牛腩煲').length,
        1,
      );
      expect(updated.shop.avoid, contains('冻柠茶'));
    });
  });

  group('DecisionEngine four-tier fallback', () {
    late AppDatabase db;
    late DriftShopRepository repo;
    final DateTime anchor = DateTime(2026, 12, 14, 12);

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      await db.seedIfEmpty(now: anchor);
      repo = DriftShopRepository(db);
    });

    tearDown(() async {
      await db.close();
    });

    test('permanently excludes avoided shops and ranks mustRevisit by decay',
        () async {
      final List<ShopAggregate> shops = await repo.watchAllShops().first;
      final DecisionResult result = DecisionEngine.recommend(
        allShops: shops,
        query: const DecisionQuery(),
        now: anchor,
      );

      expect(
        result.candidates.any(
          (DecisionCandidate c) => c.aggregate.shop.status == ShopStatus.avoided,
        ),
        isFalse,
      );
      expect(result.candidates.length, 3);
      // 老陈记潮汕鲜牛肉 (65d) > 阿婆老灶牛腩煲 (42d) > 炭火屋·鸟金 (28d)
      expect(result.candidates.first.aggregate.shop.id, 'shop-hotpot');
    });

    test('falls back to Tier 2 relaxed budget and casual shops', () async {
      final List<ShopAggregate> shops = await repo.watchAllShops().first;
      final DecisionResult result = DecisionEngine.recommend(
        allShops: shops,
        query: const DecisionQuery(maxPrice: 50),
        now: anchor,
      );

      expect(result.tierUsed, DecisionTier.tier2RelaxedRecall);
      // 山雀烘焙所 (¥42, casual) and 阿婆老灶 (¥58 <= 50*1.2=60) are eligible
      expect(
        result.candidates.map((c) => c.aggregate.shop.id),
        containsAll(<String>['shop-croissant', 'shop-brisket']),
      );
    });

    test('falls back to Tier 4 when nothing matches', () async {
      final List<ShopAggregate> shops = await repo.watchAllShops().first;
      final DecisionResult result = DecisionEngine.recommend(
        allShops: shops,
        query: const DecisionQuery(
          categories: <String>['云南野生菌火锅'],
          maxPrice: 30,
        ),
        now: anchor,
      );

      expect(result.tierUsed, DecisionTier.tier4ExternalFallback);
      expect(result.isZeroMatch, isTrue);
      expect(result.suggestedDirections, contains('云南野生菌火锅'));
    });

    test('matches shop tags in DecisionEngine keyword recall', () async {
      final List<ShopAggregate> shops = await repo.watchAllShops().first;
      final DecisionResult result = DecisionEngine.recommend(
        allShops: shops,
        query: const DecisionQuery(keywords: <String>['深夜食堂']),
        now: anchor,
      );

      expect(result.candidates, isNotEmpty);
      expect(result.candidates.first.aggregate.shop.id, 'shop-yakitori');
    });
  });

  group('LLM intent parser & geo transform', () {
    test('extractJsonFromResponse handles markdown fenced JSON', () {
      final Map<String, dynamic> parsed =
          OpenAiCompatibleIntentParser.extractJsonFromResponse(<String, dynamic>{
        'choices': <Map<String, dynamic>>[
          <String, dynamic>{
            'message': <String, dynamic>{
              'content': '```json\n{"maxPrice": 60, "flavors": ["热乎", "不辣"]}\n```',
            },
          },
        ],
      });
      final DecisionQuery query = DecisionQuery.fromJson(parsed);
      expect(query.maxPrice, 60);
      expect(query.flavors, <String>['热乎', '不辣']);
    });

    test('LocalRuleIntentParser parses budget, flavor, days and OpenAI falls back',
        () async {
      const LocalRuleIntentParser local = LocalRuleIntentParser();
      final DecisionQuery parsed = await local.parse(
        '想吃点热乎的、不辣、人均60以内、30天没去的粤菜',
      );
      expect(parsed.maxPrice, 60);
      expect(parsed.flavors, containsAll(<String>['热乎', '不辣']));
      expect(parsed.minDaysAgo, 30);
      expect(parsed.categories, contains('粤菜'));
      expect(parsed.usedLocalFallback, isTrue);

      final OpenAiCompatibleIntentParser remoteWithoutKey =
          OpenAiCompatibleIntentParser(apiKey: '');
      final DecisionQuery fallbackResult =
          await remoteWithoutKey.parse('人均50以内不辣火锅');
      expect(fallbackResult.maxPrice, 50);
      expect(fallbackResult.flavors, contains('不辣'));
      expect(fallbackResult.categories, contains('火锅'));
      expect(fallbackResult.usedLocalFallback, isTrue);
    });

    test('CoordTransform shifts WGS-84 inside China to GCJ-02', () {
      final GcjPoint gcj = CoordTransform.wgs84ToGcj02(31.22352, 121.44581);
      final double shift = CoordTransform.distanceMeters(
        const GcjPoint(31.22352, 121.44581),
        gcj,
      );
      expect(shift, greaterThan(100));
      expect(shift, lessThan(800));
    });
  });

  group('Release cold-start (no demo data)', () {
    late AppDatabase db;
    late DriftShopRepository repo;
    final DateTime anchor = DateTime(2026, 12, 15, 12);

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
      repo = DriftShopRepository(db);
    });

    tearDown(() async {
      await db.close();
    });

    test('ensureDefaultCollection creates only col-private without demo shops',
        () async {
      await db.ensureDefaultCollection(now: anchor);
      // Calling again should be idempotent.
      await db.ensureDefaultCollection(now: anchor);

      final List<TasteCollection> cols = await repo.watchCollections().first;
      final List<ShopAggregate> shops = await repo.watchAllShops().first;
      expect(cols.length, 1);
      expect(cols.first.id, 'col-private');
      expect(cols.first.name, '我的私藏');
      expect(cols.first.isWiki, isFalse);
      expect(shops, isEmpty);
    });

    test('can create first shop cleanly after ensureDefaultCollection',
        () async {
      await db.ensureDefaultCollection(now: anchor);
      final String id = await repo.createShop(
        const NewShopInput(
          name: '家门口小面馆',
          area: '静安区',
          category: '面馆',
          price: 28,
          status: ShopStatus.mustRevisit,
          collectionIds: <String>[],
        ),
        now: anchor,
      );

      final ShopAggregate? created = await repo.watchShopById(id).first;
      expect(created, isNotNull);
      expect(created!.shop.name, '家门口小面馆');
      expect(
        created.collections.map((TasteCollection c) => c.id),
        <String>['col-private'],
      );
    });

    test('ensureDefaultCollection followed by seedIfEmpty does not conflict',
        () async {
      await db.ensureDefaultCollection(now: anchor);
      await db.seedIfEmpty(now: anchor);

      final List<TasteCollection> cols = await repo.watchCollections().first;
      final List<ShopAggregate> shops = await repo.watchAllShops().first;
      expect(cols.length, 3);
      expect(shops.length, 6);
    });
  });

  group('Collection management (edit & delete)', () {
    late AppDatabase db;
    late DriftShopRepository repo;
    final DateTime anchor = DateTime(2026, 12, 15, 12);

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      repo = DriftShopRepository(db);
      await db.ensureDefaultCollection(now: anchor);
    });

    tearDown(() async {
      await db.close();
    });

    test('updateCollection renames and toggles shared invite code', () async {
      final String colId = await repo.createCollection(
        name: '周末咖啡',
        isWiki: false,
      );

      await repo.updateCollection(
        collectionId: colId,
        name: '周末咖啡地图',
        isWiki: true,
        now: anchor.add(const Duration(minutes: 5)),
      );

      List<TasteCollection> cols = await repo.watchCollections().first;
      TasteCollection updated = cols.firstWhere((TasteCollection c) => c.id == colId);
      expect(updated.name, '周末咖啡地图');
      expect(updated.isWiki, isTrue);
      expect(updated.inviteCode, isNotNull);
      expect(updated.inviteCode, isNotEmpty);

      await repo.updateCollection(
        collectionId: colId,
        name: '私藏咖啡',
        isWiki: false,
        now: anchor.add(const Duration(minutes: 10)),
      );

      cols = await repo.watchCollections().first;
      updated = cols.firstWhere((TasteCollection c) => c.id == colId);
      expect(updated.name, '私藏咖啡');
      expect(updated.isWiki, isFalse);
      expect(updated.inviteCode, isNull);

      // Default collection can be renamed but remains personal (non-shared).
      await repo.updateCollection(
        collectionId: kDefaultCollectionId,
        name: '常去清单',
        isWiki: true,
        now: anchor.add(const Duration(minutes: 15)),
      );
      cols = await repo.watchCollections().first;
      final TasteCollection defaultCol = cols.firstWhere(
        (TasteCollection c) => c.id == kDefaultCollectionId,
      );
      expect(defaultCol.name, '常去清单');
      expect(defaultCol.isWiki, isFalse);
      expect(defaultCol.inviteCode, isNull);
    });

    test('deleteCollection forbids deleting default collection', () async {
      await expectLater(
        repo.deleteCollection(kDefaultCollectionId, now: anchor),
        throwsStateError,
      );
    });

    test('deleteCollection migrates orphan shops into default collection without deleting shops',
        () async {
      final String colA = await repo.createCollection(
        name: '公司午饭',
        isWiki: true,
      );
      final String colB = await repo.createCollection(
        name: '周末探店',
        isWiki: false,
      );

      final String exclusiveShopId = await repo.createShop(
        NewShopInput(
          name: '独占小面',
          status: ShopStatus.mustRevisit,
          collectionIds: <String>[colA],
        ),
        now: anchor,
      );
      final String sharedShopId = await repo.createShop(
        NewShopInput(
          name: '多集合烤肉',
          status: ShopStatus.mustRevisit,
          collectionIds: <String>[colA, colB],
        ),
        now: anchor,
      );

      final int migrated = await repo.deleteCollection(
        colA,
        now: anchor.add(const Duration(minutes: 1)),
      );
      expect(migrated, 1);

      final List<TasteCollection> cols = await repo.watchCollections().first;
      expect(cols.any((TasteCollection c) => c.id == colA), isFalse);

      final ShopAggregate? exclusive = await repo.watchShopById(exclusiveShopId).first;
      expect(exclusive, isNotNull);
      expect(
        exclusive!.collections.map((TasteCollection c) => c.id).toList(),
        <String>[kDefaultCollectionId],
      );

      final ShopAggregate? shared = await repo.watchShopById(sharedShopId).first;
      expect(shared, isNotNull);
      expect(
        shared!.collections.map((TasteCollection c) => c.id).toList(),
        <String>[colB],
      );
    });
  });
}
