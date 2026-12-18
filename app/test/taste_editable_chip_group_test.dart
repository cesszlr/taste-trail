import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:taste_trail/core/theme/taste_trail_theme.dart';
import 'package:taste_trail/core/widgets/widgets.dart';

class _EditableChipHarness extends StatefulWidget {
  const _EditableChipHarness({required this.initialItems});

  final List<String> initialItems;

  @override
  State<_EditableChipHarness> createState() => _EditableChipHarnessState();
}

class _EditableChipHarnessState extends State<_EditableChipHarness> {
  late List<String> _items;
  final Set<String> _selected = <String>{'火锅'};
  bool _editing = false;

  @override
  void initState() {
    super.initState();
    _items = List<String>.of(widget.initialItems);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            TasteEditableSectionHeader(
              title: '品类',
              isEditing: _editing,
              doneButtonKey: const Key('done_btn'),
              onDone: () => setState(() => _editing = false),
            ),
            const SizedBox(height: 4),
            TasteEditableChipGroup(
              items: _items,
              selectedItems: _selected,
              isEditing: _editing,
              onEnterEditMode: () => setState(() => _editing = true),
              onTapItem: (String item) {
                setState(() {
                  if (_selected.contains(item)) {
                    _selected.remove(item);
                  } else {
                    _selected.add(item);
                  }
                });
              },
              onDeleteItem: (String item) {
                setState(() {
                  _items.remove(item);
                  _selected.remove(item);
                });
              },
              onReorder: (int oldIndex, int newIndex) {
                setState(() {
                  final String moved = _items.removeAt(oldIndex);
                  _items.insert(newIndex, moved);
                });
              },
              trailing: const TasteChip(
                key: Key('add_chip'),
                label: '+ 新增',
                tone: TasteChipTone.tinted,
              ),
            ),
            const SizedBox(height: 80),
            const Text('空白区域'),
          ],
        ),
      ),
    );
  }
}

void main() {
  group('TasteEditableChipGroup', () {
    testWidgets(
      'keeps zero layout shift between normal and edit modes and matches trailing chip height',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: TasteTrailTheme.light(),
            home: const MediaQuery(
              data: MediaQueryData(disableAnimations: true),
              child: _EditableChipHarness(
                initialItems: <String>['中餐', '火锅', '粉面快餐', '烧烤', '咖啡甜品'],
              ),
            ),
          ),
        );

        // Normal mode hides done button.
        expect(find.byKey(const Key('done_btn')), findsNothing);

        final Map<String, Rect> normalRects = <String, Rect>{
          for (final String label in <String>['中餐', '火锅', '粉面快餐', '烧烤', '咖啡甜品'])
            label: tester.getRect(
              find.ancestor(
                of: find.text(label),
                matching: find.byType(TasteChip),
              ),
            ),
        };
        final Rect normalAddRect = tester.getRect(
          find.byKey(const Key('add_chip')),
        );

        // Trailing "+ 新增" chip must match regular chip height.
        expect(
          normalAddRect.height,
          closeTo(normalRects['中餐']!.height, 0.01),
        );

        // Long-press a chip to enter edit mode.
        await tester.longPress(find.text('中餐'));
        await tester.pump(const Duration(milliseconds: 250));

        expect(find.byKey(const Key('done_btn')), findsOneWidget);

        // Verify every chip's Rect is completely unchanged in edit mode.
        for (final MapEntry<String, Rect> entry in normalRects.entries) {
          final Rect editRect = tester.getRect(
            find.ancestor(
              of: find.text(entry.key),
              matching: find.byType(TasteChip),
            ),
          );
          expect(editRect.left, closeTo(entry.value.left, 0.01));
          expect(editRect.top, closeTo(entry.value.top, 0.01));
          expect(editRect.width, closeTo(entry.value.width, 0.01));
          expect(editRect.height, closeTo(entry.value.height, 0.01));
        }
        final Rect editAddRect = tester.getRect(
          find.byKey(const Key('add_chip')),
        );
        expect(editAddRect, normalAddRect);
        expect(editAddRect.height, closeTo(normalRects['中餐']!.height, 0.01));
      },
    );

    testWidgets(
      'blocks chip body tap in edit mode, deletes via badge, and only exits via done button',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: TasteTrailTheme.light(),
            home: const _EditableChipHarness(
              initialItems: <String>['中餐', '火锅', '烧烤'],
            ),
          ),
        );

        // Long-press to enter edit mode.
        await tester.longPress(find.text('中餐'));
        await tester.pump(const Duration(milliseconds: 220));
        expect(find.byKey(const Key('done_btn')), findsOneWidget);

        // Tapping chip body in edit mode does not toggle selection.
        TasteChip chipBefore = tester.widget<TasteChip>(
          find.ancestor(
            of: find.text('中餐'),
            matching: find.byType(TasteChip),
          ),
        );
        expect(chipBefore.selected, isFalse);
        await tester.tap(find.text('中餐'));
        await tester.pump(const Duration(milliseconds: 50));
        TasteChip chipAfter = tester.widget<TasteChip>(
          find.ancestor(
            of: find.text('中餐'),
            matching: find.byType(TasteChip),
          ),
        );
        expect(chipAfter.selected, isFalse);

        // Tapping blank space does NOT exit edit mode.
        await tester.tap(find.text('空白区域'));
        await tester.pump(const Duration(milliseconds: 50));
        expect(find.byKey(const Key('done_btn')), findsOneWidget);

        // Tapping floating delete badge removes the chip.
        await tester.tap(find.bySemanticsLabel('删除中餐'));
        await tester.pump(const Duration(milliseconds: 200));
        expect(find.text('中餐'), findsNothing);
        expect(find.byKey(const Key('done_btn')), findsOneWidget);

        // Tapping Done exits edit mode.
        await tester.tap(find.byKey(const Key('done_btn')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('done_btn')), findsNothing);
      },
    );

    testWidgets(
      'supports seamless long-press drag from normal mode and direct drag in edit mode',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: TasteTrailTheme.light(),
            home: const _EditableChipHarness(
              initialItems: <String>['中餐', '火锅', '烧烤'],
            ),
          ),
        );

        final Offset start = tester.getCenter(find.text('中餐'));
        final Offset target = tester.getCenter(find.text('烧烤'));

        // Seamless long-press and drag without lifting finger.
        final TestGesture gesture = await tester.startGesture(start);
        await tester.pump(const Duration(milliseconds: 400));
        await gesture.moveTo(target);
        await tester.pump(const Duration(milliseconds: 50));
        await gesture.up();
        await tester.pump(const Duration(milliseconds: 200));

        // Should now be in edit mode and "中餐" moved to the right of "烧烤".
        expect(find.byKey(const Key('done_btn')), findsOneWidget);
        expect(
          tester.getCenter(find.text('中餐')).dx,
          greaterThan(tester.getCenter(find.text('火锅')).dx),
        );

        // Direct drag in edit mode (no long press delay needed).
        final Offset dragStart = tester.getCenter(find.text('烧烤'));
        final Offset dragTarget = tester.getCenter(find.text('火锅'));
        await tester.dragFrom(dragStart, dragTarget - dragStart);
        await tester.pump(const Duration(milliseconds: 200));

        expect(
          tester.getCenter(find.text('烧烤')).dx,
          lessThan(tester.getCenter(find.text('火锅')).dx),
        );
      },
    );
  });
}
