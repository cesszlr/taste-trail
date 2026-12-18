import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:taste_trail/core/database/shop_status.dart';
import 'package:taste_trail/core/theme/taste_trail_theme.dart';
import 'package:taste_trail/core/widgets/widgets.dart';

Widget _wrap(Widget child, {bool disableAnimations = false}) {
  return MaterialApp(
    theme: TasteTrailTheme.light(),
    home: MediaQuery(
      data: MediaQueryData(disableAnimations: disableAnimations),
      child: Scaffold(body: Center(child: child)),
    ),
  );
}

void main() {
  testWidgets('TasteTrailMotion.resolve respects disableAnimations', (
    WidgetTester tester,
  ) async {
    late Duration normalDuration;
    late Duration reducedDuration;

    await tester.pumpWidget(
      _wrap(
        Builder(
          builder: (BuildContext context) {
            normalDuration = TasteTrailMotion.resolve(
              context,
              TasteTrailMotion.fast,
            );
            return const SizedBox.shrink();
          },
        ),
        disableAnimations: false,
      ),
    );
    expect(normalDuration, TasteTrailMotion.fast);

    await tester.pumpWidget(
      _wrap(
        Builder(
          builder: (BuildContext context) {
            reducedDuration = TasteTrailMotion.resolve(
              context,
              TasteTrailMotion.fast,
            );
            return const SizedBox.shrink();
          },
        ),
        disableAnimations: true,
      ),
    );
    expect(reducedDuration, Duration.zero);
  });

  testWidgets('TastePressScale scales on pointer down/up and respects enabled', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        const TastePressScale(
          pressedScale: 0.95,
          child: SizedBox(width: 100, height: 44, child: Text('按压测试')),
        ),
      ),
    );

    AnimatedScale scaleWidget() =>
        tester.widget<AnimatedScale>(find.byType(AnimatedScale));

    expect(scaleWidget().scale, 1.0);

    final TestGesture gesture = await tester.startGesture(
      tester.getCenter(find.text('按压测试')),
    );
    await tester.pump();
    expect(scaleWidget().scale, 0.95);

    await gesture.up();
    await tester.pumpAndSettle();
    expect(scaleWidget().scale, 1.0);

    await tester.pumpWidget(
      _wrap(
        const TastePressScale(
          enabled: false,
          pressedScale: 0.95,
          child: SizedBox(width: 100, height: 44, child: Text('禁用测试')),
        ),
      ),
    );

    final TestGesture disabledGesture = await tester.startGesture(
      tester.getCenter(find.text('禁用测试')),
    );
    await tester.pump();
    expect(scaleWidget().scale, 1.0);
    await disabledGesture.up();
    await tester.pumpAndSettle();
  });

  testWidgets('StatusStamp transitions cleanly between statuses', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _wrap(const StatusStamp(status: ShopStatus.wishlist)),
    );
    expect(find.text(ShopStatus.wishlist.label), findsOneWidget);

    await tester.pumpWidget(
      _wrap(const StatusStamp(status: ShopStatus.mustRevisit)),
    );
    await tester.pumpAndSettle();
    expect(find.text(ShopStatus.mustRevisit.label), findsOneWidget);

    await tester.pumpWidget(
      _wrap(const StatusStamp(status: ShopStatus.triedOnce)),
    );
    await tester.pumpAndSettle();
    expect(find.text(ShopStatus.triedOnce.label), findsOneWidget);
  });

  testWidgets('DishBoardPair animates inline add input inside IntrinsicHeight', (
    WidgetTester tester,
  ) async {
    bool showInline = false;
    final TextEditingController controller = TextEditingController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      _wrap(
        StatefulBuilder(
          builder: (BuildContext context, StateSetter setState) {
            return SizedBox(
              width: 340,
              child: DishBoardPair(
                mustOrder: const <String>['招牌牛肉面'],
                avoid: const <String>['凉拌黄瓜'],
                onAddMustOrder: () => setState(() => showInline = !showInline),
                inlineAddChild: showInline
                    ? TasteTextField(
                        controller: controller,
                        hintText: '回车添加必点菜',
                      )
                    : null,
              ),
            );
          },
        ),
      ),
    );

    expect(find.byType(TasteTextField), findsNothing);
    await tester.tap(find.text('+ 补菜'));
    await tester.pumpAndSettle();
    expect(find.byType(TasteTextField), findsOneWidget);

    await tester.tap(find.text('+ 补菜'));
    await tester.pumpAndSettle();
    expect(find.byType(TasteTextField), findsNothing);
  });

  testWidgets('showTasteDialog opens and dismisses cleanly with transition', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        Builder(
          builder: (BuildContext context) {
            return TasteButton(
              label: '打开弹窗',
              onTap: () => showTasteDialog<void>(
                context: context,
                title: '动效弹窗',
                contentBuilder: (_) => const Text('内容区'),
                actionsBuilder: (BuildContext dialogCtx) => <Widget>[
                  TasteDialogCancelButton(
                    onTap: () => Navigator.of(dialogCtx).pop(),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );

    await tester.tap(find.text('打开弹窗'));
    await tester.pumpAndSettle();
    expect(find.text('动效弹窗'), findsOneWidget);

    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();
    expect(find.text('动效弹窗'), findsNothing);
  });

  testWidgets('TasteChip constrains width and ellipsizes when maxWidth is set', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        const TasteChip(
          key: Key('long_model_chip'),
          label: 'deepseek-ai/DeepSeek-V4.1-Flash-Super-Long-Model',
          tone: TasteChipTone.softTint,
          maxWidth: 148,
        ),
      ),
    );

    final Size chipSize = tester.getSize(find.byKey(const Key('long_model_chip')));
    expect(chipSize.width, lessThanOrEqualTo(148));
    final Text textWidget = tester.widget<Text>(
      find.text('deepseek-ai/DeepSeek-V4.1-Flash-Super-Long-Model'),
    );
    expect(textWidget.maxLines, 1);
    expect(textWidget.overflow, TextOverflow.ellipsis);
  });
}
