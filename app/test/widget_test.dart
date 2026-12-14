import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:taste_trail/app/app.dart';
import 'package:taste_trail/core/database/app_database.dart';
import 'package:taste_trail/core/database/database_provider.dart';

void main() {
  testWidgets(
    'TasteTrail 3-Tab shell renders prototype-aligned UI and quick log sheet',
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
          ],
          child: const TasteTrailApp(),
        ),
      );

      for (int i = 0; i < 10; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump(const Duration(milliseconds: 50));
      }

      expect(find.text('味迹'), findsOneWidget);
      expect(find.text('降温喝热汤'), findsOneWidget);
      expect(find.text('阿婆老灶牛腩煲'), findsOneWidget);

      await tester.tap(find.text('吃什么'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('今天吃什么'), findsOneWidget);
      expect(find.text('预览 0 匹配兜底'), findsOneWidget);
      expect(find.text('红榜必点'), findsOneWidget);

      await tester.tap(find.text('我的'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('外观主题（实时联动双版品牌规范）'), findsOneWidget);
      expect(find.text('+ 新建集合'), findsOneWidget);

      await tester.tap(find.text('+ 记一家'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('记一家'), findsOneWidget);
      expect(find.text('添加菜品或门头照（最多 3 张）'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 100));
      await tester.runAsync(() => db.close());
    },
    timeout: const Timeout(Duration(seconds: 20)),
  );
}
