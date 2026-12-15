import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:taste_trail/core/database/app_database.dart';
import 'package:taste_trail/core/database/database_provider.dart';
import 'package:taste_trail/core/database/shop_status.dart';
import 'package:taste_trail/core/lbs/amap_lbs_service.dart';
import 'package:taste_trail/core/lbs/geo_models.dart';
import 'package:taste_trail/core/lbs/lbs_provider.dart';
import 'package:taste_trail/core/theme/taste_trail_theme.dart';
import 'package:taste_trail/features/library/data/shop_repository.dart';
import 'package:taste_trail/features/shop_map/domain/shop_map_filter.dart';
import 'package:taste_trail/features/shop_map/presentation/shop_map_screen.dart';

class _FakeLbsService implements LbsService {
  _FakeLbsService(this.position);

  final GcjPoint? position;

  @override
  void initialize(BuildContext context, {required bool privacyAgreed}) {}

  @override
  Future<GcjPoint?> getCurrentPosition() async => position;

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
  }) async => const <NearbyPoi>[];

  @override
  Future<List<NearbyPoi>> searchKeywordPois(
    String keyword, {
    GcjPoint? center,
    String? city,
  }) async => const <NearbyPoi>[];
}

void main() {
  Future<void> pumpDrift(WidgetTester tester, {int cycles = 5}) async {
    for (int i = 0; i < cycles; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 25)),
      );
      await tester.pump(const Duration(milliseconds: 80));
    }
  }

  testWidgets(
    'ShopMapScreen filters avoided by default, shows unmapped sheet, and toggles preview card on marker/map tap',
    (WidgetTester tester) async {
      late AppDatabase db;
      late String mappedShopId;
      await tester.runAsync(() async {
        db = AppDatabase(NativeDatabase.memory());
        final ShopRepository repo = DriftShopRepository(db);
        await db.seedIfEmpty();
        final List<Shop> existing = await db.select(db.shops).get();
        mappedShopId = existing
            .firstWhere((Shop s) => s.status != ShopStatus.avoided && s.latitude != null)
            .id;

        // Add one unmapped shop without coordinates.
        await repo.createShop(
          const NewShopInput(
            name: '手工无坐标煎饼摊',
            area: '胡同口',
            category: '小吃',
            status: ShopStatus.mustRevisit,
            collectionIds: <String>['c_private'],
          ),
        );
      });

      final GoRouter router = GoRouter(
        initialLocation: '/map',
        routes: <RouteBase>[
          GoRoute(
            path: '/map',
            builder: (BuildContext context, GoRouterState state) {
              return ShopMapScreen(
                initialArgs: const ShopMapInitialArgs(),
                debugMapBuilder: (
                  BuildContext context, {
                  required bool isDark,
                  required bool showMyLocation,
                  required ValueChanged<String> onMarkerTap,
                  required VoidCallback onMapTap,
                }) {
                  return Stack(
                    children: <Widget>[
                      Positioned.fill(
                        child: GestureDetector(
                          key: const Key('fake_map_bg'),
                          onTap: onMapTap,
                          child: const ColoredBox(color: Color(0xFFEFECE6)),
                        ),
                      ),
                      Center(
                        child: ElevatedButton(
                          key: const Key('fake_marker_tap'),
                          onPressed: () => onMarkerTap(mappedShopId),
                          child: const Text('TapMarker'),
                        ),
                      ),
                    ],
                  );
                },
              );
            },
          ),
          GoRoute(
            path: '/shop/:id',
            builder: (BuildContext context, GoRouterState state) =>
                Scaffold(body: Text('Detail:${state.pathParameters['id']}')),
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            lbsServiceProvider.overrideWithValue(
              _FakeLbsService(const GcjPoint(39.936, 116.454)),
            ),
          ],
          child: MaterialApp.router(
            theme: TasteTrailTheme.light(),
            routerConfig: router,
          ),
        ),
      );
      await pumpDrift(tester, cycles: 8);

      // 1. Unmapped shop badge is visible and opens sheet on tap.
      expect(find.byKey(const Key('shop_map_unmapped_pill')), findsOneWidget);
      expect(find.text('1 家无坐标'), findsOneWidget);

      await tester.tap(find.byKey(const Key('shop_map_unmapped_pill')));
      await tester.pumpAndSettle();
      expect(find.text('暂无坐标的店铺（1）'), findsOneWidget);
      expect(find.text('手工无坐标煎饼摊'), findsOneWidget);

      // Close sheet.
      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();

      // 2. Preview card is hidden initially, then opens on marker tap.
      expect(find.byKey(const Key('shop_map_preview_pager')), findsNothing);
      await tester.tap(find.byKey(const Key('fake_marker_tap')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('shop_map_preview_pager')), findsOneWidget);
      expect(find.byKey(Key('shop_map_card_$mappedShopId')), findsOneWidget);
      expect(find.byKey(Key('shop_map_nav_$mappedShopId')), findsOneWidget);

      // 3. Tapping blank map dismisses preview card.
      await tester.tapAt(const Offset(24, 300));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('shop_map_preview_pager')), findsNothing);

      // 4. Switching to "已拔草" filter updates visible count without crashing.
      await tester.tap(find.byKey(const Key('map_status_avoided')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('shop_map_count_label')), findsOneWidget);

      await tester.runAsync(() async => db.close());
    },
  );
}
