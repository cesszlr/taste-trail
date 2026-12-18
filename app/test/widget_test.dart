import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:taste_trail/app/app.dart';
import 'package:taste_trail/core/database/app_database.dart';
import 'package:taste_trail/core/database/database_provider.dart';
import 'package:taste_trail/core/llm/ai_recommendation_models.dart';
import 'package:taste_trail/core/llm/ai_recommender_service.dart';
import 'package:taste_trail/core/llm/llm_config.dart';
import 'package:taste_trail/core/llm/llm_provider.dart';
import 'package:taste_trail/features/library/domain/shop_aggregate.dart';

class _FakeAiRecommenderService implements AiRecommenderService {
  final List<AiRecommendationRequest> requests = <AiRecommendationRequest>[];

  @override
  Future<AiRecommendationResult> recommend(
    AiRecommendationRequest request,
  ) async {
    requests.add(request);
    final List<ShopAggregate> eligible = request.allShops
        .where((ShopAggregate agg) => agg.shop.status.isRecommendable)
        .toList(growable: false);
    final List<AiRecommendedPick> picks = eligible
        .take(request.limit)
        .toList(growable: false)
        .asMap()
        .entries
        .map(
          (MapEntry<int, ShopAggregate> entry) => AiRecommendedPick(
            aggregate: entry.value,
            roleLabel: entry.key == 0 ? '稳妥熟店' : '久违老店',
            reason: '结合你的口味与回访天数精选',
          ),
        )
        .toList(growable: false);

    return AiRecommendationResult(
      picks: picks,
      summary: 'AI 已结合你的食迹挑出 ${picks.length} 家好店',
      eligibleShopCount: eligible.length,
    );
  }

  @override
  Future<String> testConnection(LlmConfig config) async {
    return '连接成功（${config.trimmedModel}）';
  }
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

  Future<AppDatabase> pumpTasteTrailApp(
    WidgetTester tester, {
    Map<String, Object> initialPrefs = const <String, Object>{},
    AiRecommenderService? fakeAiService,
  }) async {
    SharedPreferences.setMockInitialValues(initialPrefs);
    late AppDatabase db;
    await tester.runAsync(() async {
      db = AppDatabase(NativeDatabase.memory());
      await db.seedIfEmpty();
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          if (fakeAiService != null)
            aiRecommenderServiceProvider.overrideWithValue(fakeAiService),
        ],
        child: const TasteTrailApp(),
      ),
    );

    await pumpDrift(tester, cycles: 8);
    return db;
  }

  testWidgets(
    'TasteTrail 3-Tab shell renders prototype-aligned UI and quick log sheet',
    (WidgetTester tester) async {
      final AppDatabase db = await pumpTasteTrailApp(tester);

      expect(find.text('味迹'), findsOneWidget);
      expect(find.text('降温喝热汤'), findsOneWidget);
      expect(find.text('阿婆老灶牛腩煲'), findsOneWidget);

      await tester.tap(find.text('吃什么'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('今天吃什么'), findsOneWidget);
      expect(find.text('先配置你的 AI 模型'), findsOneWidget);
      expect(find.byKey(const Key('decide_go_configure_button')), findsOneWidget);

      await tester.tap(find.text('我的'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('外观主题'), findsOneWidget);
      expect(find.text('AI 推荐模型'), findsOneWidget);
      expect(find.text('+ 新建集合'), findsOneWidget);

      await tester.tap(find.text('+ 记一家'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('记一家'), findsOneWidget);
      expect(find.text('更多记忆 · 选填'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 100));
      await tester.runAsync(() => db.close());
    },
    timeout: const Timeout(Duration(seconds: 20)),
  );

  testWidgets(
    'Library search by dish, scenario preset navigation, detail checkin & delete',
    (WidgetTester tester) async {
      final _FakeAiRecommenderService fakeAi = _FakeAiRecommenderService();
      final AppDatabase db = await pumpTasteTrailApp(
        tester,
        initialPrefs: const <String, Object>{
          'taste_trail_llm_base_url': 'https://api.deepseek.com/v1',
          'taste_trail_llm_api_key': 'sk-mock-key-1234',
          'taste_trail_llm_model': 'deepseek-chat',
        },
        fakeAiService: fakeAi,
      );

      // 1. Top bar search by dish name ('吊龙' -> '老陈记潮汕鲜牛肉').
      await tester.tap(find.byKey(const Key('library_search_toggle')));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.enterText(
        find.byKey(const Key('library_search_input')),
        '吊龙',
      );
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('老陈记潮汕鲜牛肉'), findsOneWidget);
      expect(find.text('山雀烘焙所'), findsNothing);

      // Close search to restore full list.
      await tester.tap(find.byKey(const Key('library_search_toggle')));
      await tester.pump(const Duration(milliseconds: 200));

      // 2. Open ShopDetailScreen and test checkin modal & delete.
      await tester.tap(find.text('阿婆老灶牛腩煲'));
      await pumpDrift(tester, cycles: 6);
      expect(find.text('置顶一句话记忆'), findsOneWidget);
      expect(find.text('所属集合'), findsOneWidget);

      await tester.tap(find.byKey(const Key('detail_primary_checkin_button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      await tester.enterText(
        find.byKey(const Key('checkin_note_input')),
        '冬天再吃依然稳',
      );
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump(const Duration(milliseconds: 200));
      await tester.ensureVisible(
        find.byKey(const Key('confirm_checkin_button')),
      );
      await tester.tap(find.byKey(const Key('confirm_checkin_button')));
      await pumpDrift(tester, cycles: 5);
      expect(find.text('冬天再吃依然稳'), findsOneWidget);

      // Delete shop via More menu.
      await tester.tap(find.byKey(const Key('detail_more_button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      await tester.ensureVisible(find.byKey(const Key('detail_action_delete')));
      await tester.tap(find.byKey(const Key('detail_action_delete')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      await tester.tap(find.byKey(const Key('confirm_delete_shop_button')));
      await pumpDrift(tester, cycles: 5);
      expect(find.text('阿婆老灶牛腩煲'), findsNothing);

      // 3. Scenario chip carries preset into DecideScreen + blind box draw.
      await tester.ensureVisible(find.text('40天没去的老店'));
      await tester.tap(find.text('40天没去的老店'));
      await pumpDrift(tester, cycles: 4);
      expect(find.text('今天吃什么'), findsOneWidget);
      await tester.ensureVisible(find.byKey(const Key('blind_box_draw_button')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('blind_box_draw_button')));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('盲盒已锁定'), findsOneWidget);

      // 4. Empty state when all shops deleted shows 0-record onboarding.
      await tester.tap(find.text('食迹'));
      await pumpDrift(tester, cycles: 4);
      await tester.runAsync(() async {
        await db.delete(db.shopPhotos).go();
        await db.delete(db.checkinLogs).go();
        await db.delete(db.shopCollections).go();
        await db.delete(db.shops).go();
      });
      await pumpDrift(tester, cycles: 5);
      expect(find.text('记下你最近吃过的一家好店'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 100));
      await tester.runAsync(() => db.close());
    },
    timeout: const Timeout(Duration(seconds: 25)),
  );

  testWidgets(
    'Library pins collections/status header on scroll and filters by tags with AND logic',
    (WidgetTester tester) async {
      final AppDatabase db = await pumpTasteTrailApp(tester);

      // Verify sticky header remains pinned at top after scrolling down.
      final Finder stickyHeader = find.byKey(const Key('library_sticky_header'));
      expect(stickyHeader, findsOneWidget);
      final double initialY = tester.getTopLeft(stickyHeader).dy;

      await tester.drag(
        find.byKey(const Key('library_scroll_view')),
        const Offset(0, -320),
      );
      await tester.pumpAndSettle();
      final double scrolledY = tester.getTopLeft(stickyHeader).dy;
      expect(scrolledY, lessThanOrEqualTo(initialY));
      expect(find.text('全部食迹'), findsOneWidget);
      expect(find.byKey(const Key('library_tag_filter_button')), findsOneWidget);

      // Open tag filter bottom sheet and select two tags ('热乎' + '不辣').
      await tester.tap(find.byKey(const Key('library_tag_filter_button')));
      await tester.pumpAndSettle();
      expect(find.text('按标签筛选'), findsOneWidget);

      await tester.tap(find.byKey(const Key('tag_filter_option_热乎')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('tag_filter_option_不辣')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('tag_filter_apply_button')));
      await tester.pumpAndSettle();

      // Active tags bar appears with badge count on filter button.
      expect(find.text('标签·2'), findsOneWidget);
      expect(find.byKey(const Key('library_active_tags_bar')), findsOneWidget);
      expect(find.text('阿婆老灶牛腩煲'), findsOneWidget);
      expect(find.text('山雀烘焙所'), findsNothing);

      // Clear all selected tags restores full list.
      await tester.tap(find.byKey(const Key('clear_selected_tags_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('library_active_tags_bar')), findsNothing);
      expect(find.text('标签'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 100));
      await tester.runAsync(() => db.close());
    },
    timeout: const Timeout(Duration(seconds: 20)),
  );

  testWidgets(
    'Mine tab manages local collections (edit & delete) without collaboration UI',
    (WidgetTester tester) async {
      final AppDatabase db = await pumpTasteTrailApp(tester);

      await tester.tap(find.text('我的'));
      await pumpDrift(tester, cycles: 5);

      expect(find.text('我的集合'), findsOneWidget);
      expect(find.textContaining('Wiki'), findsNothing);
      expect(find.textContaining('共享集合'), findsNothing);
      expect(find.textContaining('邀请好友'), findsNothing);

      // Default collection menu should not offer delete.
      final Finder defaultMenu = find.byKey(const Key('collection_menu_col-private'));
      await tester.ensureVisible(defaultMenu);
      await tester.tap(defaultMenu);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('collection_action_edit')), findsOneWidget);
      expect(find.byKey(const Key('collection_action_delete')), findsNothing);
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      // Edit a non-default collection name.
      final Finder weekendMenu = find.byKey(const Key('collection_menu_col-weekend'));
      await tester.ensureVisible(weekendMenu);
      await tester.tap(weekendMenu);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('collection_action_edit')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('edit_collection_name_input')),
        '周末约饭清单',
      );
      await tester.tap(find.byKey(const Key('edit_collection_save_button')));
      await pumpDrift(tester, cycles: 5);
      expect(find.text('周末约饭清单'), findsOneWidget);

      // Delete the renamed collection.
      await tester.ensureVisible(weekendMenu);
      await tester.tap(weekendMenu);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('collection_action_delete')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirm_delete_collection_button')));
      await pumpDrift(tester, cycles: 5);
      expect(find.text('周末约饭清单'), findsNothing);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 100));
      await tester.runAsync(() => db.close());
    },
    timeout: const Timeout(Duration(seconds: 20)),
  );

  testWidgets(
    'Chinese localization for text menu, compact long AI model chip, and smooth pick switching',
    (WidgetTester tester) async {
      final _FakeAiRecommenderService fakeAi = _FakeAiRecommenderService();
      final AppDatabase db = await pumpTasteTrailApp(
        tester,
        initialPrefs: const <String, Object>{
          'taste_trail_llm_base_url': 'https://api.siliconflow.cn/v1',
          'taste_trail_llm_api_key': 'sk-mock-key-1234',
          'taste_trail_llm_model': 'deepseek-ai/DeepSeek-V4.1-Flash',
        },
        fakeAiService: fakeAi,
      );

      await tester.tap(find.text('吃什么'));
      await tester.pumpAndSettle();

      // 1. Verify Chinese localization is active (Paste/Copy menu uses 中文).
      final BuildContext ctx = tester.element(find.text('今天吃什么'));
      expect(MaterialLocalizations.of(ctx).pasteButtonLabel, '粘贴');
      expect(MaterialLocalizations.of(ctx).copyButtonLabel, '复制');

      // 2. Verify long model name strips org prefix and stays compact.
      final Finder chipFinder = find.byKey(const Key('decide_ai_config_chip'));
      expect(chipFinder, findsOneWidget);
      expect(find.text('DeepSeek-V4.1-Flash'), findsOneWidget);
      expect(tester.getSize(chipFinder).width, lessThanOrEqualTo(148));

      // 3. Trigger AI recommendation and switch between picks smoothly.
      await tester.tap(find.byKey(const Key('decide_recommend_button')));
      await pumpDrift(tester, cycles: 5);
      await tester.pumpAndSettle();

      final Finder secondPickRole = find.text('久违老店').first;
      await tester.tap(secondPickRole);
      await tester.pump(const Duration(milliseconds: 120));
      await tester.pumpAndSettle();
      expect(find.textContaining('推荐理由：'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 100));
      await tester.runAsync(() => db.close());
    },
    timeout: const Timeout(Duration(seconds: 25)),
  );
}
