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
import 'package:taste_trail/core/theme/taste_trail_theme.dart';
import 'package:taste_trail/features/library/data/shop_repository.dart';
import 'package:taste_trail/features/library/domain/shop_aggregate.dart';
import 'package:taste_trail/features/log_entry/data/quick_categories_provider.dart';
import 'package:taste_trail/features/log_entry/presentation/quick_log_sheet.dart';

class _NoopLbsService implements LbsService {
  @override
  void initialize(BuildContext context, {required bool privacyAgreed}) {}

  @override
  Future<GcjPoint?> getCurrentPosition() async => null;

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

        // Delete an existing category.
        final Finder deleteDefaultCategory = find.bySemanticsLabel('删除本帮面馆');
        await tester.ensureVisible(deleteDefaultCategory);
        await tester.tap(deleteDefaultCategory);
        await tester.pumpAndSettle();
        expect(find.text('本帮面馆'), findsNothing);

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
          find.widgetWithText(TextField, '输入店名（支持无 POI 街边小摊）'),
          '彩云之南小馆',
        );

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
  });
}
