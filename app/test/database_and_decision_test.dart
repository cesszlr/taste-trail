import 'dart:math';

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:taste_trail/core/database/app_database.dart';
import 'package:taste_trail/core/database/shop_status.dart';
import 'package:taste_trail/core/lbs/geo_models.dart';
import 'package:taste_trail/core/llm/ai_recommendation_models.dart';
import 'package:taste_trail/core/llm/ai_recommender_service.dart';
import 'package:taste_trail/core/llm/llm_config.dart';
import 'package:taste_trail/core/llm/llm_config_provider.dart';
import 'package:taste_trail/core/llm/shop_context_builder.dart';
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
          note: '转正后升级心头好',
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

  group('ShopContextBuilder & AI recommender', () {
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

    test('permanently excludes avoided shops and scopes by collection',
        () async {
      final List<ShopAggregate> shops = await repo.watchAllShops().first;
      final BuiltShopContext allCtx = ShopContextBuilder.build(
        allShops: shops,
        now: anchor,
        random: Random(42),
      );

      expect(
        allCtx.entries.any(
          (IndexedShopEntry e) => e.aggregate.shop.status == ShopStatus.avoided,
        ),
        isFalse,
      );
      expect(allCtx.entries.length, 5);
      expect(allCtx.promptText, contains('#1 |'));
      expect(allCtx.promptText, contains('心头好'));

      // Verify `triedOnce` (止于一刷) is checked-in, shows no decay bar, and is excluded from recommendations.
      expect(ShopStatus.triedOnce.isCheckedIn, isTrue);
      expect(ShopStatus.triedOnce.showsDecayBar, isFalse);
      expect(ShopStatus.triedOnce.isRecommendable, isFalse);

      await repo.createShop(
        const NewShopInput(
          name: '某高端法餐',
          category: '西餐',
          area: '静安',
          status: ShopStatus.triedOnce,
          price: 520,
          note: '味道还行但性价比不高，体验一次刚好',
          collectionIds: <String>['col-private'],
        ),
        now: anchor,
      );
      final List<ShopAggregate> updatedShops = await repo.watchAllShops().first;
      final BuiltShopContext updatedCtx = ShopContextBuilder.build(
        allShops: updatedShops,
        now: anchor,
        random: Random(42),
      );
      expect(
        updatedCtx.entries.any(
          (IndexedShopEntry e) =>
              e.aggregate.shop.status == ShopStatus.triedOnce,
        ),
        isFalse,
      );
      expect(updatedCtx.entries.length, 5);

      final BuiltShopContext weekendCtx = ShopContextBuilder.build(
        allShops: shops,
        collectionId: 'col-weekend',
        now: anchor,
        random: Random(42),
      );
      expect(
        weekendCtx.entries.every(
          (IndexedShopEntry e) =>
              e.aggregate.collections.any((c) => c.id == 'col-weekend'),
        ),
        isTrue,
      );
    });

    test('marks excluded shops, respects maxShops cap, and shuffles order',
        () async {
      final List<ShopAggregate> shops = await repo.watchAllShops().first;
      final BuiltShopContext ctx = ShopContextBuilder.build(
        allShops: shops,
        excludeShopIds: const <String>{'shop-hotpot'},
        now: anchor,
        random: Random(7),
      );

      final IndexedShopEntry hotpotEntry = ctx.entries.firstWhere(
        (IndexedShopEntry e) => e.aggregate.shop.id == 'shop-hotpot',
      );
      expect(hotpotEntry.line, contains('[本轮已推]'));

      final BuiltShopContext capped = ShopContextBuilder.build(
        allShops: shops,
        maxShops: 2,
        now: anchor,
        random: Random(7),
      );
      expect(capped.entries.length, 2);
      expect(capped.totalEligible, 5);
    });

    test('parses fenced/wrapped JSON and filters hallucinated or duplicate indexes',
        () async {
      final List<ShopAggregate> shops = await repo.watchAllShops().first;
      final BuiltShopContext ctx = ShopContextBuilder.build(
        allShops: shops,
        now: anchor,
        random: Random(1),
      );

      final Map<String, dynamic> decoded =
          OpenAiCompatibleRecommenderService.extractJsonFromResponse(
        <String, dynamic>{
          'choices': <Map<String, dynamic>>[
            <String, dynamic>{
              'message': <String, dynamic>{
                'content':
                    '好的，为你精选如下：\n```json\n{"summary": "降温适合暖胃老店", "picks": [{"index": 1, "role": "稳妥熟店", "reason": "久未回访的心头好"}, {"index": 1, "role": "重复项", "reason": "应去重"}, {"index": 999, "role": "幻觉店", "reason": "应过滤"}, {"index": "#2", "role": "惊喜探索", "reason": "换换口味"}], "suggestedDirections": ["潮汕火锅", "粤菜砂锅"]}\n```',
              },
            },
          ],
        },
      );

      final AiRecommendationResult result =
          OpenAiCompatibleRecommenderService.parseRecommendationPayload(
        decoded,
        indexMap: ctx.indexMap,
        totalEligible: ctx.totalEligible,
      );

      expect(result.summary, '降温适合暖胃老店');
      expect(result.picks.length, 2);
      expect(result.picks[0].aggregate.shop.id, ctx.indexMap[1]!.shop.id);
      expect(result.picks[0].roleLabel, '稳妥熟店');
      expect(result.picks[1].aggregate.shop.id, ctx.indexMap[2]!.shop.id);
      expect(result.suggestedDirections, <String>['潮汕火锅', '粤菜砂锅']);
    });

    test('throws notConfigured when API key is missing and maps Dio errors',
        () async {
      final List<ShopAggregate> shops = await repo.watchAllShops().first;
      final OpenAiCompatibleRecommenderService service =
          OpenAiCompatibleRecommenderService(config: const LlmConfig());

      await expectLater(
        () => service.recommend(AiRecommendationRequest(allShops: shops)),
        throwsA(
          isA<AiRecommendException>().having(
            (AiRecommendException e) => e.type,
            'type',
            AiRecommendErrorType.notConfigured,
          ),
        ),
      );

      final AiRecommendException authErr =
          OpenAiCompatibleRecommenderService.mapDioException(
        DioException(
          requestOptions: RequestOptions(path: '/chat/completions'),
          response: Response<dynamic>(
            requestOptions: RequestOptions(path: '/chat/completions'),
            statusCode: 401,
          ),
          type: DioExceptionType.badResponse,
        ),
      );
      expect(authErr.type, AiRecommendErrorType.auth);

      final AiRecommendException rateErr =
          OpenAiCompatibleRecommenderService.mapDioException(
        DioException(
          requestOptions: RequestOptions(path: '/chat/completions'),
          response: Response<dynamic>(
            requestOptions: RequestOptions(path: '/chat/completions'),
            statusCode: 429,
          ),
          type: DioExceptionType.badResponse,
        ),
      );
      expect(rateErr.type, AiRecommendErrorType.rateLimit);
    });

    test('LlmConfigController persists and clears configuration', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final ProviderContainer container = ProviderContainer();
      addTearDown(container.dispose);

      expect(container.read(llmConfigControllerProvider).isConfigured, isFalse);

      await container.read(llmConfigControllerProvider.notifier).save(
            const LlmConfig(
              baseUrl: 'https://api.openai.com/v1/',
              apiKey: 'sk-test-1234567890',
              model: 'gpt-4o-mini',
            ),
          );

      final LlmConfig saved = container.read(llmConfigControllerProvider);
      expect(saved.isConfigured, isTrue);
      expect(saved.baseUrl, 'https://api.openai.com/v1');
      expect(saved.maskedApiKey, 'sk-t••••7890');

      await container.read(llmConfigControllerProvider.notifier).clear();
      expect(container.read(llmConfigControllerProvider).isConfigured, isFalse);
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
