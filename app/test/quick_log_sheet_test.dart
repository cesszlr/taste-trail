import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:taste_trail/core/database/app_database.dart';
import 'package:taste_trail/core/database/database_provider.dart';
import 'package:taste_trail/core/lbs/amap_lbs_service.dart';
import 'package:taste_trail/core/lbs/geo_models.dart';
import 'package:taste_trail/core/lbs/lbs_provider.dart';
import 'package:taste_trail/core/media/photo_storage_service.dart';
import 'package:taste_trail/core/theme/taste_trail_theme.dart';
import 'package:taste_trail/features/library/data/shop_repository.dart';
import 'package:taste_trail/features/library/domain/shop_aggregate.dart';
import 'package:taste_trail/features/log_entry/data/quick_categories_provider.dart';
import 'package:taste_trail/features/log_entry/data/quick_tags_provider.dart';
import 'package:taste_trail/features/log_entry/presentation/quick_log_sheet.dart';

class _NoopLbsService implements LbsService {
  _NoopLbsService({
    this.accessStatus = LocationAccessStatus.granted,
  });

  final LocationAccessStatus accessStatus;
  bool openedSettings = false;

  @override
  void initialize(BuildContext context, {required bool privacyAgreed}) {}

  @override
  Future<GcjPoint?> getCurrentPosition() async => null;

  @override
  Future<LocationAccessStatus> getLocationAccessStatus() async => accessStatus;

  @override
  Future<bool> openLocationSettings() async {
    openedSettings = true;
    return true;
  }

  @override
  Future<List<NearbyPoi>> searchAroundPois(
    GcjPoint center, {
    String? keyword,
    int radiusMeters = 300,
  }) async => const <NearbyPoi>[];

  @override
  Future<List<NearbyPoi>> searchKeywordPois(
    String keyword, {
    GcjPoint? center,
    String? city,
  }) async => const <NearbyPoi>[];
}

class _FakePoiLbsService implements LbsService {
  int aroundKeywordCalls = 0;
  int keywordFallbackCalls = 0;

  @override
  void initialize(BuildContext context, {required bool privacyAgreed}) {}

  @override
  Future<GcjPoint?> getCurrentPosition() async =>
      const GcjPoint(31.22352, 121.44581);

  @override
  Future<LocationAccessStatus> getLocationAccessStatus() async =>
      LocationAccessStatus.granted;

  @override
  Future<bool> openLocationSettings() async => true;

  @override
  Future<List<NearbyPoi>> searchAroundPois(
    GcjPoint center, {
    String? keyword,
    int radiusMeters = 300,
  }) async {
    if (keyword != null && keyword.isNotEmpty) {
      aroundKeywordCalls++;
      if (keyword.contains('复兴')) {
        return const <NearbyPoi>[];
      }
      return const <NearbyPoi>[
        NearbyPoi(
          id: 'poi-around-kw-1',
          name: '老盛昌汤包馆',
          point: GcjPoint(31.224, 121.446),
          address: '南京西路1200号',
          businessArea: '静安寺',
          category: '本帮面馆',
          price: 28,
          distanceMeters: 180,
        ),
      ];
    }
    return const <NearbyPoi>[
      NearbyPoi(
        id: 'poi-1',
        name: '静安老面馆',
        point: GcjPoint(31.2236, 121.4459),
        address: '愚园路88号',
        businessArea: '静安寺',
        category: '本帮面馆',
        price: 36,
        distanceMeters: 42,
      ),
      NearbyPoi(
        id: 'poi-2',
        name: '阿婆老灶牛腩煲',
        point: GcjPoint(31.22352, 121.44581),
        address: '愚园路68号',
        businessArea: '静安寺',
        category: '粤菜砂锅',
        price: 58,
        distanceMeters: 68,
      ),
    ];
  }

  @override
  Future<List<NearbyPoi>> searchKeywordPois(
    String keyword, {
    GcjPoint? center,
    String? city,
  }) async {
    keywordFallbackCalls++;
    return const <NearbyPoi>[
      NearbyPoi(
        id: 'poi-search-1',
        name: '复兴砂锅粥',
        point: GcjPoint(31.215, 121.451),
        address: '复兴中路100号',
        businessArea: '淮海中路',
        category: '粤菜砂锅',
        price: 52,
        distanceMeters: 1520,
      ),
    ];
  }
}

class _DeniedPhotoStorageService implements PhotoStorageService {
  @override
  Future<String?> pickFromCamera() async =>
      throw const PhotoPermissionDeniedException('相机');

  @override
  Future<List<String>> pickFromGallery({int maxCount = 3}) async =>
      throw const PhotoPermissionDeniedException('相册');
}

class _FakePhotoStorageService implements PhotoStorageService {
  @override
  Future<String?> pickFromCamera() async => 'assets/seed/brisket.jpg';

  @override
  Future<List<String>> pickFromGallery({int maxCount = 3}) async =>
      const <String>['assets/seed/hotpot.jpg'];
}

void main() {
  group('QuickCategories provider', () {
    test(
      'loads defaults, supports add/remove, and persists via SharedPreferences',
      () async {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        final ProviderContainer container = ProviderContainer();
        addTearDown(container.dispose);

        expect(container.read(quickCategoriesProvider), defaultQuickCategories);

        await container
            .read(quickCategoriesProvider.notifier)
            .addCategory('云贵菜');
        await container
            .read(quickCategoriesProvider.notifier)
            .addCategory('  云贵菜  ');
        await container
            .read(quickCategoriesProvider.notifier)
            .removeCategory('本帮面馆');

        final List<String> updated = container.read(quickCategoriesProvider);
        expect(updated, contains('云贵菜'));
        expect(updated, isNot(contains('本帮面馆')));
        expect(updated.where((String c) => c == '云贵菜').length, 1);

        // Re-create container to verify SharedPreferences persistence.
        final ProviderContainer reloaded = ProviderContainer();
        addTearDown(reloaded.dispose);
        reloaded.read(quickCategoriesProvider);
        await Future<void>.delayed(const Duration(milliseconds: 20));
        expect(reloaded.read(quickCategoriesProvider), updated);
      },
    );
  });

  group('QuickTags provider', () {
    test(
      'loads defaults, supports add/remove, and persists via SharedPreferences',
      () async {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        final ProviderContainer container = ProviderContainer();
        addTearDown(container.dispose);

        expect(container.read(quickTagsProvider), defaultQuickTags);

        await container.read(quickTagsProvider.notifier).addTag('停车方便');
        await container.read(quickTagsProvider.notifier).addTag('  停车方便  ');
        await container.read(quickTagsProvider.notifier).removeTag('需排队');

        final List<String> updated = container.read(quickTagsProvider);
        expect(updated, contains('停车方便'));
        expect(updated, isNot(contains('需排队')));
        expect(updated.where((String t) => t == '停车方便').length, 1);

        final ProviderContainer reloaded = ProviderContainer();
        addTearDown(reloaded.dispose);
        reloaded.read(quickTagsProvider);
        await Future<void>.delayed(const Duration(milliseconds: 20));
        expect(reloaded.read(quickTagsProvider), updated);
      },
    );
  });

  group('QuickLogSheet widget', () {
    testWidgets(
      'supports deleting/adding categories and adding multiple red/black dishes',
      (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        late AppDatabase db;
        await tester.runAsync(() async {
          db = AppDatabase(NativeDatabase.memory());
          await db.seedIfEmpty();
        });

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appDatabaseProvider.overrideWithValue(db),
              lbsServiceProvider.overrideWithValue(_NoopLbsService()),
            ],
            child: MaterialApp(
              theme: TasteTrailTheme.light(),
              home: Scaffold(
                body: Builder(
                  builder: (BuildContext context) => Center(
                    child: ElevatedButton(
                      onPressed: () => showQuickLogSheet(context),
                      child: const Text('打开记一家'),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('打开记一家'));
        await tester.pumpAndSettle();

        expect(find.text('记一家'), findsOneWidget);
        expect(find.text('本帮面馆'), findsOneWidget);

        // Enter manage mode and delete an existing category.
        await tester.tap(find.byKey(const Key('manage_categories_button')));
        await tester.pumpAndSettle();
        final Finder deleteDefaultCategory = find.bySemanticsLabel('删除本帮面馆');
        await tester.ensureVisible(deleteDefaultCategory);
        await tester.tap(deleteDefaultCategory);
        await tester.pumpAndSettle();
        expect(find.text('本帮面馆'), findsNothing);
        await tester.tap(find.byKey(const Key('manage_categories_button')));
        await tester.pumpAndSettle();

        // Add a new category.
        await tester.ensureVisible(find.byKey(const Key('add_category_chip')));
        await tester.tap(find.byKey(const Key('add_category_chip')));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('new_category_input')),
          '云贵菜',
        );
        await tester.tap(find.byKey(const Key('confirm_add_category_button')));
        await tester.pumpAndSettle();
        expect(find.text('云贵菜'), findsOneWidget);

        // Enter shop name.
        await tester.enterText(
          find.byKey(const Key('shop_name_input')),
          '彩云之南小馆',
        );

        // Expand optional memory section.
        final Finder toggleOptional = find.byKey(
          const Key('toggle_optional_fields_button'),
        );
        await tester.ensureVisible(toggleOptional);
        await tester.tap(toggleOptional);
        await tester.pumpAndSettle();

        // Add multiple red-list dishes (plus remove one, plus leave one pending).
        final Finder mustInput = find.byKey(const Key('must_dish_input'));
        final Finder addMustBtn = find.byKey(const Key('add_must_dish_button'));
        await tester.ensureVisible(mustInput);
        await tester.pumpAndSettle();
        await tester.enterText(mustInput, '招牌米线');
        await tester.pumpAndSettle();
        await tester.ensureVisible(addMustBtn);
        await tester.pumpAndSettle();
        await tester.tap(addMustBtn);
        await tester.pumpAndSettle();

        await tester.enterText(mustInput, '铜锅洋芋焖饭');
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();

        expect(find.text('招牌米线'), findsOneWidget);
        expect(find.text('铜锅洋芋焖饭'), findsOneWidget);
        expect(find.text('已加 2 条'), findsOneWidget);

        // Remove one added dish chip.
        final Finder deleteMustDish = find.bySemanticsLabel('删除铜锅洋芋焖饭');
        await tester.ensureVisible(deleteMustDish);
        await tester.pumpAndSettle();
        await tester.tap(deleteMustDish);
        await tester.pumpAndSettle();
        expect(find.text('铜锅洋芋焖饭'), findsNothing);
        expect(find.text('已加 1 条'), findsOneWidget);

        // Leave a second red dish typed in the field so saving merges both.
        await tester.ensureVisible(mustInput);
        await tester.pumpAndSettle();
        await tester.enterText(mustInput, '油鸡枞');

        // Add multiple black-list dishes.
        final Finder avoidInput = find.byKey(const Key('avoid_dish_input'));
        final Finder addAvoidBtn = find.byKey(
          const Key('add_avoid_dish_button'),
        );
        await tester.ensureVisible(avoidInput);
        await tester.pumpAndSettle();
        await tester.enterText(avoidInput, '酸木瓜鱼');
        await tester.pumpAndSettle();
        await tester.ensureVisible(addAvoidBtn);
        await tester.pumpAndSettle();
        await tester.tap(addAvoidBtn);
        await tester.pumpAndSettle();

        await tester.enterText(avoidInput, '过甜玫瑰饮');
        await tester.pumpAndSettle();
        await tester.tap(addAvoidBtn);
        await tester.pumpAndSettle();

        expect(find.text('酸木瓜鱼'), findsOneWidget);
        expect(find.text('过甜玫瑰饮'), findsOneWidget);
        expect(find.text('已加 2 条'), findsOneWidget);

        // Save shop.
        await tester.ensureVisible(find.text('保存'));
        await tester.tap(find.text('保存'));
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)),
        );
        await tester.pumpAndSettle();

        late List<ShopAggregate> allShops;
        await tester.runAsync(() async {
          allShops = await DriftShopRepository(db).watchAllShops().first;
        });

        final ShopAggregate saved = allShops.firstWhere(
          (ShopAggregate s) => s.shop.name == '彩云之南小馆',
        );
        expect(saved.shop.category, '云贵菜');
        expect(saved.shop.mustOrder, <String>['招牌米线', '油鸡枞']);
        expect(saved.shop.avoid, <String>['酸木瓜鱼', '过甜玫瑰饮']);

        // Re-open QuickLogSheet and verify customized categories persisted.
        await tester.tap(find.text('打开记一家'));
        await tester.pumpAndSettle();
        expect(find.text('本帮面馆'), findsNothing);
        expect(find.text('云贵菜'), findsOneWidget);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(milliseconds: 100));
        await tester.runAsync(() => db.close());
      },
      timeout: const Timeout(Duration(seconds: 20)),
    );

    testWidgets(
      'supports POI switching, photo picking, duplicate prompt, and edit mode',
      (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        late AppDatabase db;
        await tester.runAsync(() async {
          db = AppDatabase(NativeDatabase.memory());
          await db.seedIfEmpty();
        });

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appDatabaseProvider.overrideWithValue(db),
              lbsServiceProvider.overrideWithValue(_FakePoiLbsService()),
              photoStorageServiceProvider.overrideWithValue(
                _FakePhotoStorageService(),
              ),
            ],
            child: MaterialApp(
              theme: TasteTrailTheme.light(),
              home: Scaffold(
                body: Builder(
                  builder: (BuildContext context) => Center(
                    child: ElevatedButton(
                      onPressed: () => showQuickLogSheet(context),
                      child: const Text('打开记一家'),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('打开记一家'));
        await tester.pumpAndSettle();

        // Nearby POI auto-filled into shop name input.
        expect(find.text('静安老面馆'), findsOneWidget);

        // Expand optional fields and pick photos from camera and gallery, verify cover badge & remove.
        final Finder toggleOptional = find.byKey(
          const Key('toggle_optional_fields_button'),
        );
        await tester.ensureVisible(toggleOptional);
        await tester.tap(toggleOptional);
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.byKey(const Key('photo_camera_button')));
        await tester.tap(find.byKey(const Key('photo_camera_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('photo_gallery_button')));
        await tester.pumpAndSettle();
        expect(find.text('封面'), findsOneWidget);

        // Clear shop name to show nearby POI suggestions, switch to existing shop ('阿婆老灶牛腩煲'), and trigger duplicate dialog.
        await tester.ensureVisible(
          find.byKey(const Key('clear_shop_name_button')),
        );
        await tester.tap(find.byKey(const Key('clear_shop_name_button')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('poi_suggestion_list')), findsOneWidget);
        expect(find.text('阿婆老灶牛腩煲'), findsOneWidget);
        await tester.tap(find.byKey(const Key('poi_suggestion_item_1')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('quick_log_save_button')));
        await tester.pumpAndSettle();

        expect(find.text('该店已在集合中'), findsOneWidget);
        await tester.tap(find.text('直接 +1 再打卡'));
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)),
        );
        await tester.pumpAndSettle();

        late ShopAggregate? brisket;
        await tester.runAsync(() async {
          brisket = await DriftShopRepository(db)
              .watchShopById('shop-brisket')
              .first;
        });
        expect(brisket!.shop.visits, 4);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(milliseconds: 100));
        await tester.runAsync(() => db.close());
      },
      timeout: const Timeout(Duration(seconds: 20)),
    );

    testWidgets(
      'supports quick multi-select tags, expanding to add/manage tags, and persisting',
      (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        late AppDatabase db;
        await tester.runAsync(() async {
          db = AppDatabase(NativeDatabase.memory());
          await db.seedIfEmpty();
        });

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appDatabaseProvider.overrideWithValue(db),
              lbsServiceProvider.overrideWithValue(_NoopLbsService()),
            ],
            child: MaterialApp(
              theme: TasteTrailTheme.light(),
              home: Scaffold(
                body: Builder(
                  builder: (BuildContext context) => Center(
                    child: ElevatedButton(
                      onPressed: () => showQuickLogSheet(context),
                      child: const Text('打开记一家'),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('打开记一家'));
        await tester.pumpAndSettle();

        // Upper section exposes quick tag row (first 5 presets).
        expect(find.text('标签 · 选填'), findsOneWidget);
        expect(find.text('热乎'), findsOneWidget);
        expect(find.text('一人食'), findsOneWidget);

        // Select two quick tags from upper row.
        await tester.ensureVisible(find.text('热乎'));
        await tester.tap(find.text('热乎'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('一人食'));
        await tester.tap(find.text('一人食'));
        await tester.pumpAndSettle();
        expect(find.text('标签 · 选填（已选 2）'), findsOneWidget);

        // Expand optional section via the tags expand button to see full tag pool & add custom tag.
        await tester.ensureVisible(find.byKey(const Key('expand_tags_button')));
        await tester.tap(find.byKey(const Key('expand_tags_button')));
        await tester.pumpAndSettle();

        expect(find.text('深夜食堂'), findsOneWidget);
        await tester.ensureVisible(find.text('深夜食堂'));
        await tester.tap(find.text('深夜食堂'));
        await tester.pumpAndSettle();

        // Add a custom tag and verify it is auto-selected.
        await tester.ensureVisible(find.byKey(const Key('add_tag_chip')));
        await tester.tap(find.byKey(const Key('add_tag_chip')));
        await tester.pumpAndSettle();
        await tester.enterText(find.byKey(const Key('new_tag_input')), '停车方便');
        await tester.tap(find.byKey(const Key('confirm_add_tag_button')));
        await tester.pumpAndSettle();
        expect(find.text('停车方便'), findsOneWidget);

        // Delete a preset tag in manage mode.
        final Finder manageTagsBtn = find.byKey(const Key('manage_tags_button'));
        await tester.ensureVisible(manageTagsBtn);
        await tester.pumpAndSettle();
        await tester.tap(manageTagsBtn);
        await tester.pumpAndSettle();
        final Finder deleteTag = find.bySemanticsLabel('删除需排队');
        await tester.ensureVisible(deleteTag);
        await tester.pumpAndSettle();
        await tester.tap(deleteTag);
        await tester.pumpAndSettle();
        expect(find.text('需排队'), findsNothing);
        await tester.ensureVisible(manageTagsBtn);
        await tester.pumpAndSettle();
        await tester.tap(manageTagsBtn);
        await tester.pumpAndSettle();

        // Enter shop name and save.
        final Finder shopNameInput = find.byKey(const Key('shop_name_input'));
        await tester.ensureVisible(shopNameInput);
        await tester.pumpAndSettle();
        await tester.enterText(shopNameInput, '深夜面摊');
        await tester.tap(find.byKey(const Key('quick_log_save_button')));
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)),
        );
        await tester.pumpAndSettle();

        late List<ShopAggregate> allShops;
        await tester.runAsync(() async {
          allShops = await DriftShopRepository(db).watchAllShops().first;
        });

        final ShopAggregate saved = allShops.firstWhere(
          (ShopAggregate s) => s.shop.name == '深夜面摊',
        );
        expect(saved.shop.tags, <String>['热乎', '一人食', '深夜食堂', '停车方便']);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(milliseconds: 100));
        await tester.runAsync(() => db.close());
      },
      timeout: const Timeout(Duration(seconds: 20)),
    );

    testWidgets(
      'auto-suggests nearby POIs on typing, falls back to keyword search, and unbinds POI on rename',
      (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        final _FakePoiLbsService fakeLbs = _FakePoiLbsService();
        late AppDatabase db;
        await tester.runAsync(() async {
          db = AppDatabase(NativeDatabase.memory());
          await db.seedIfEmpty();
        });

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appDatabaseProvider.overrideWithValue(db),
              lbsServiceProvider.overrideWithValue(fakeLbs),
            ],
            child: MaterialApp(
              theme: TasteTrailTheme.light(),
              home: const Scaffold(body: QuickLogSheet()),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Manual search button is removed.
        expect(find.byKey(const Key('poi_search_button')), findsNothing);

        // Type keyword -> after 350ms debounce, nearby POI list pops up.
        await tester.enterText(find.byKey(const Key('shop_name_input')), '汤包');
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pumpAndSettle();

        expect(fakeLbs.aroundKeywordCalls, 1);
        expect(find.byKey(const Key('poi_suggestion_list')), findsOneWidget);
        expect(find.text('老盛昌汤包馆'), findsOneWidget);
        expect(find.text('180m'), findsOneWidget);

        // Selecting a suggestion fills name & collapses list.
        await tester.tap(find.byKey(const Key('poi_suggestion_item_0')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('poi_suggestion_list')), findsNothing);

        // Typing keyword with no nearby hit falls back to keyword search.
        await tester.enterText(find.byKey(const Key('shop_name_input')), '复兴');
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pumpAndSettle();
        expect(fakeLbs.keywordFallbackCalls, 1);
        expect(find.text('复兴砂锅粥'), findsOneWidget);
        expect(find.text('1.5km'), findsOneWidget);

        // Select fallback POI, then manually rename -> unbinds POI coordinates.
        await tester.tap(find.byKey(const Key('poi_suggestion_item_0')));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('shop_name_input')),
          '自定义街边小摊',
        );
        await tester.pump(const Duration(milliseconds: 100));
        await tester.tap(find.byKey(const Key('quick_log_save_button')));
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)),
        );
        await tester.pumpAndSettle();

        late List<ShopAggregate> allShops;
        await tester.runAsync(() async {
          allShops = await DriftShopRepository(db).watchAllShops().first;
        });
        final ShopAggregate saved = allShops.firstWhere(
          (ShopAggregate s) => s.shop.name == '自定义街边小摊',
        );
        expect(saved.shop.poiId, isNull);
        expect(saved.shop.latitude, isNull);
        expect(saved.shop.longitude, isNull);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(milliseconds: 100));
        await tester.runAsync(() => db.close());
      },
      timeout: const Timeout(Duration(seconds: 20)),
    );

    testWidgets(
      'shows non-blocking location permission banner and handles denied photo permission gracefully',
      (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        final _NoopLbsService deniedLbs = _NoopLbsService(
          accessStatus: LocationAccessStatus.deniedForever,
        );
        late AppDatabase db;
        await tester.runAsync(() async {
          db = AppDatabase(NativeDatabase.memory());
          await db.seedIfEmpty();
        });

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appDatabaseProvider.overrideWithValue(db),
              lbsServiceProvider.overrideWithValue(deniedLbs),
              photoStorageServiceProvider.overrideWithValue(
                _DeniedPhotoStorageService(),
              ),
            ],
            child: MaterialApp(
              theme: TasteTrailTheme.light(),
              home: const Scaffold(body: QuickLogSheet()),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('location_permission_banner')),
          findsOneWidget,
        );
        await tester.tap(find.byKey(const Key('location_permission_action')));
        await tester.pumpAndSettle();
        expect(deniedLbs.openedSettings, isTrue);

        // Expand optional section and trigger camera permission denial.
        await tester.ensureVisible(
          find.byKey(const Key('toggle_optional_fields_button')),
        );
        await tester.tap(
          find.byKey(const Key('toggle_optional_fields_button')),
        );
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.byKey(const Key('photo_camera_button')));
        await tester.tap(find.byKey(const Key('photo_camera_button')));
        await tester.pumpAndSettle();

        expect(find.text('未获得相机权限，请在系统设置中开启'), findsOneWidget);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(milliseconds: 100));
        await tester.runAsync(() => db.close());
      },
      timeout: const Timeout(Duration(seconds: 20)),
    );
  });
}
