import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/database/shop_status.dart';
import '../../../core/lbs/geo_models.dart';
import '../../../core/lbs/lbs_provider.dart';
import '../../../core/theme/taste_trail_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../library/data/shop_repository.dart';
import '../../library/data/shop_repository_provider.dart';
import '../../library/domain/shop_aggregate.dart';
import '../data/quick_categories_provider.dart';

Future<void> showQuickLogSheet(
  BuildContext context, {
  String? initialCollectionId,
}) {
  final TasteTrailColors c = context.ttColors;
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: c.bgSurface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (BuildContext ctx) =>
        QuickLogSheet(initialCollectionId: initialCollectionId),
  );
}

class QuickLogSheet extends ConsumerStatefulWidget {
  const QuickLogSheet({super.key, this.initialCollectionId});

  final String? initialCollectionId;

  @override
  ConsumerState<QuickLogSheet> createState() => _QuickLogSheetState();
}

class _QuickLogSheetState extends ConsumerState<QuickLogSheet> {
  static const List<ShopStatus> _statusOrder = <ShopStatus>[
    ShopStatus.mustRevisit,
    ShopStatus.casual,
    ShopStatus.avoided,
    ShopStatus.wishlist,
  ];

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _newCategoryController = TextEditingController();
  final FocusNode _newCategoryFocusNode = FocusNode();
  final TextEditingController _mustController = TextEditingController();
  final TextEditingController _avoidController = TextEditingController();
  final TextEditingController _priceController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();

  final List<String> _mustDishes = <String>[];
  final List<String> _avoidDishes = <String>[];

  late String _category;
  bool _categoryTouched = false;
  bool _addingCategory = false;
  ShopStatus _status = ShopStatus.mustRevisit;
  late String _collectionId = widget.initialCollectionId ?? 'col-private';
  NearbyPoi? _matchedPoi;
  bool _locating = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final List<String> initialCategories = ref.read(quickCategoriesProvider);
    _category = initialCategories.isNotEmpty ? initialCategories.first : '';
    _tryLocateNearby();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _newCategoryController.dispose();
    _newCategoryFocusNode.dispose();
    _mustController.dispose();
    _avoidController.dispose();
    _priceController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _tryLocateNearby() async {
    setState(() => _locating = true);
    final lbs = ref.read(lbsServiceProvider);
    final GcjPoint? point = await lbs.getCurrentPosition();
    if (!mounted) return;
    if (point != null) {
      final List<NearbyPoi> pois = await lbs.searchAroundPois(
        point,
        radiusMeters: 150,
      );
      if (mounted && pois.isNotEmpty) {
        final NearbyPoi first = pois.first;
        setState(() {
          _matchedPoi = first;
          if (_nameController.text.trim().isEmpty) {
            _nameController.text = first.name;
          }
          if (!_categoryTouched && first.category.isNotEmpty) {
            _category = first.category;
          }
          if (first.price != null && _priceController.text.isEmpty) {
            _priceController.text = '${first.price}';
          }
        });
      }
    }
    if (mounted) {
      setState(() => _locating = false);
    }
  }

  void _selectCategory(String cat) {
    setState(() {
      _category = cat;
      _categoryTouched = true;
    });
  }

  Future<void> _deleteCategory(String cat, List<String> savedCategories) async {
    if (savedCategories.contains(cat)) {
      await ref.read(quickCategoriesProvider.notifier).removeCategory(cat);
      if (!mounted) return;
      final List<String> remaining = ref.read(quickCategoriesProvider);
      setState(() {
        if (_category == cat) {
          _category = remaining.isNotEmpty ? remaining.first : '';
        }
      });
      return;
    }

    setState(() {
      if (_category == cat) {
        _category = savedCategories.isNotEmpty ? savedCategories.first : '';
      }
    });
  }

  Future<void> _submitNewCategory() async {
    final String name = _newCategoryController.text.trim();
    if (name.isEmpty) return;
    await ref.read(quickCategoriesProvider.notifier).addCategory(name);
    if (!mounted) return;
    setState(() {
      _category = name;
      _categoryTouched = true;
      _addingCategory = false;
      _newCategoryController.clear();
    });
  }

  void _addDishes({
    required TextEditingController controller,
    required List<String> target,
  }) {
    final List<String> items = _splitItems(controller.text);
    if (items.isEmpty) return;
    setState(() {
      for (final String item in items) {
        if (!target.contains(item)) {
          target.add(item);
        }
      }
      controller.clear();
    });
  }

  void _removeDish(List<String> target, String dish) {
    setState(() {
      target.remove(dish);
    });
  }

  List<String> _collectDishes(List<String> added, String pendingRaw) {
    final List<String> merged = <String>[...added];
    for (final String item in _splitItems(pendingRaw)) {
      if (!merged.contains(item)) {
        merged.add(item);
      }
    }
    return merged;
  }

  Future<void> _save() async {
    final String name = _nameController.text.trim();
    if (name.isEmpty || _saving) return;
    setState(() => _saving = true);

    await ref
        .read(shopRepositoryProvider)
        .createShop(
          NewShopInput(
            name: name,
            area: _matchedPoi?.businessArea ?? '',
            category: _category,
            price: int.tryParse(_priceController.text.trim()),
            status: _status,
            collectionIds: <String>[_collectionId],
            latitude: _matchedPoi?.point.latitude,
            longitude: _matchedPoi?.point.longitude,
            poiId: _matchedPoi?.id,
            address: _matchedPoi?.address,
            mustOrder: _collectDishes(_mustDishes, _mustController.text),
            avoid: _collectDishes(_avoidDishes, _avoidController.text),
            note: _noteController.text.trim(),
          ),
        );

    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  List<String> _splitItems(String raw) {
    return raw
        .split(RegExp(r'[,，/、\n]+'))
        .map((String s) => s.trim())
        .where((String s) => s.isNotEmpty)
        .toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final TasteTrailColors c = context.ttColors;
    final List<TasteCollection> collections =
        ref.watch(allCollectionsProvider).value ?? const <TasteCollection>[];
    final List<String> savedCategories = ref.watch(quickCategoriesProvider);
    ref.listen<List<String>>(quickCategoriesProvider, (
      List<String>? prev,
      List<String> next,
    ) {
      if (!_categoryTouched &&
          _matchedPoi == null &&
          !next.contains(_category)) {
        setState(() {
          _category = next.isNotEmpty ? next.first : '';
        });
      }
    });

    final List<String> displayCategories = <String>[
      ...savedCategories,
      if (_category.isNotEmpty && !savedCategories.contains(_category))
        _category,
    ];
    final double sheetHeight = MediaQuery.sizeOf(context).height * 0.86;

    return SizedBox(
      height: sheetHeight,
      child: Column(
        children: <Widget>[
          const SizedBox(height: 10),
          Container(
            width: 38,
            height: 4,
            decoration: BoxDecoration(
              color: c.borderSubtle,
              borderRadius: BorderRadius.circular(99),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                GestureDetector(
                  onTap: () => Navigator.of(context).pop(),
                  behavior: HitTestBehavior.opaque,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Text(
                      '取消',
                      style: TextStyle(fontSize: 13, color: c.textMuted),
                    ),
                  ),
                ),
                Text(
                  '记一家',
                  style: TasteTrailTypography.serif(
                    color: c.textPrimary,
                    fontSize: 16,
                  ),
                ),
                TasteButton(
                  label: _saving ? '保存中' : '保存',
                  height: 30,
                  borderRadius: 999,
                  fontSize: 12,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  onTap: _saving ? null : _save,
                ),
              ],
            ),
          ),
          Divider(height: 1, color: c.borderSubtle),
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                18,
                14,
                18,
                MediaQuery.viewInsetsOf(context).bottom + 24,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    _locating
                        ? '必填 · 正在匹配附近餐馆…'
                        : (_matchedPoi != null
                              ? '必填 · 定位已匹配附近餐馆（3 秒可存）'
                              : '必填 · 3 项极速录入（3 秒可存）'),
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: c.brandPrimary,
                    ),
                  ),
                  const SizedBox(height: 7),
                  TasteTextField(
                    controller: _nameController,
                    hintText: '输入店名（支持无 POI 街边小摊）',
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 11,
                    ),
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: c.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    '品类（可点选、删除或新增）',
                    style: TextStyle(fontSize: 11, color: c.textMuted),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: <Widget>[
                      ...displayCategories.map((String cat) {
                        return TasteChip(
                          label: cat,
                          selected: _category == cat,
                          tone: TasteChipTone.tinted,
                          padding: const EdgeInsets.fromLTRB(10, 5, 6, 5),
                          onTap: () => _selectCategory(cat),
                          onDelete: () => _deleteCategory(cat, savedCategories),
                        );
                      }),
                      TasteChip(
                        key: const Key('add_category_chip'),
                        label: _addingCategory ? '收起' : '+ 新增品类',
                        selected: _addingCategory,
                        tone: TasteChipTone.tinted,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        onTap: () {
                          setState(() {
                            _addingCategory = !_addingCategory;
                          });
                          if (_addingCategory) {
                            _newCategoryFocusNode.requestFocus();
                          }
                        },
                      ),
                    ],
                  ),
                  if (_addingCategory) ...<Widget>[
                    const SizedBox(height: 8),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: TasteTextField(
                            key: const Key('new_category_input'),
                            controller: _newCategoryController,
                            focusNode: _newCategoryFocusNode,
                            hintText: '输入新品类名称，如：云贵菜',
                            onSubmitted: (_) => _submitNewCategory(),
                          ),
                        ),
                        const SizedBox(width: 8),
                        TasteButton(
                          key: const Key('confirm_add_category_button'),
                          label: '添加',
                          height: 36,
                          borderRadius: 9,
                          fontSize: 12,
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          onTap: _submitNewCategory,
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 12),
                  Text(
                    '状态四选一（含先存想去）',
                    style: TextStyle(fontSize: 11, color: c.textMuted),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: List<Widget>.generate(_statusOrder.length, (
                      int i,
                    ) {
                      final ShopStatus st = _statusOrder[i];
                      final bool active = _status == st;
                      return Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(left: i == 0 ? 0 : 6),
                          child: GestureDetector(
                            onTap: () => setState(() => _status = st),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 9),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: active ? c.brandCta : c.bgElevated,
                                borderRadius: BorderRadius.circular(9),
                              ),
                              child: Text(
                                st.compactLabel,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: active
                                      ? Colors.white
                                      : c.textSecondary,
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                  if (collections.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 12),
                    Text(
                      '所属集合',
                      style: TextStyle(fontSize: 11, color: c.textMuted),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: collections
                          .map((TasteCollection col) {
                            return TasteChip(
                              label: col.name,
                              selected: _collectionId == col.id,
                              tone: TasteChipTone.tinted,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              onTap: () =>
                                  setState(() => _collectionId = col.id),
                            );
                          })
                          .toList(growable: false),
                    ),
                  ],
                  const SizedBox(height: 15),
                  Divider(height: 1, color: c.borderSubtle),
                  const SizedBox(height: 13),
                  Text(
                    '选填 · 顺手记下防遗忘信息（随时可保存）',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: c.textMuted,
                    ),
                  ),
                  const SizedBox(height: 10),
                  _DishListEditor(
                    title: '红榜必点菜',
                    hintText: '如：大排拌面（回车或点添加）',
                    dishes: _mustDishes,
                    controller: _mustController,
                    isRed: true,
                    inputKey: const Key('must_dish_input'),
                    addButtonKey: const Key('add_must_dish_button'),
                    onAdd: () => _addDishes(
                      controller: _mustController,
                      target: _mustDishes,
                    ),
                    onRemove: (String dish) => _removeDish(_mustDishes, dish),
                  ),
                  const SizedBox(height: 10),
                  _DishListEditor(
                    title: '黑榜避雷菜',
                    hintText: '如：冰镇芥兰（没有可留空）',
                    dishes: _avoidDishes,
                    controller: _avoidController,
                    isRed: false,
                    inputKey: const Key('avoid_dish_input'),
                    addButtonKey: const Key('add_avoid_dish_button'),
                    onAdd: () => _addDishes(
                      controller: _avoidController,
                      target: _avoidDishes,
                    ),
                    onRemove: (String dish) => _removeDish(_avoidDishes, dish),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: <Widget>[
                      SizedBox(
                        width: 96,
                        child: TasteTextField(
                          controller: _priceController,
                          label: '人均（元）',
                          hintText: '58',
                          keyboardType: TextInputType.number,
                          style: TasteTrailTypography.mono(
                            color: c.textPrimary,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TasteTextField(
                          controller: _noteController,
                          label: '一句话短评',
                          hintText: '一句话真实感受…',
                          maxLength: 120,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 11),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 11,
                    ),
                    decoration: BoxDecoration(
                      color: c.bgElevated,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        Text(
                          '添加菜品或门头照（最多 3 张）',
                          style: TextStyle(
                            fontSize: 12,
                            color: c.textSecondary,
                          ),
                        ),
                        Text(
                          '拍照 / 相册',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: c.brandPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DishListEditor extends StatelessWidget {
  const _DishListEditor({
    required this.title,
    required this.hintText,
    required this.dishes,
    required this.controller,
    required this.isRed,
    required this.inputKey,
    required this.addButtonKey,
    required this.onAdd,
    required this.onRemove,
  });

  final String title;
  final String hintText;
  final List<String> dishes;
  final TextEditingController controller;
  final bool isRed;
  final Key inputKey;
  final Key addButtonKey;
  final VoidCallback onAdd;
  final ValueChanged<String> onRemove;

  @override
  Widget build(BuildContext context) {
    final TasteTrailColors c = context.ttColors;
    final Color cardBg = isRed ? c.brandTint : c.bgElevated;
    final Color titleColor = isRed ? c.brandPrimary : c.textSecondary;
    final Color badgeColor = isRed ? c.brandPrimary : c.textMuted;
    final Color chipBorder = isRed
        ? c.brandPrimary.withValues(alpha: 0.4)
        : c.borderSubtle;

    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(11),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Text(
                title,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: titleColor,
                ),
              ),
              Text(
                dishes.isEmpty ? '可加多条' : '已加 ${dishes.length} 条',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: badgeColor,
                ),
              ),
            ],
          ),
          if (dishes.isNotEmpty) ...<Widget>[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: dishes
                  .map((String dish) {
                    return Container(
                      padding: const EdgeInsets.fromLTRB(9, 5, 6, 5),
                      decoration: BoxDecoration(
                        color: c.bgSurface,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: chipBorder),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Text(
                            dish,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: isRed ? c.textPrimary : c.textSecondary,
                              height: 1.15,
                            ),
                          ),
                          const SizedBox(width: 4),
                          GestureDetector(
                            onTap: () => onRemove(dish),
                            behavior: HitTestBehavior.opaque,
                            child: Semantics(
                              label: '删除$dish',
                              button: true,
                              child: Padding(
                                padding: const EdgeInsets.all(2),
                                child: Icon(
                                  Icons.close_rounded,
                                  size: 13,
                                  color: badgeColor,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  })
                  .toList(growable: false),
            ),
          ],
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              Expanded(
                child: TasteTextField(
                  key: inputKey,
                  controller: controller,
                  hintText: hintText,
                  fillColor: c.bgSurface,
                  onSubmitted: (_) => onAdd(),
                ),
              ),
              const SizedBox(width: 8),
              TasteButton(
                key: addButtonKey,
                label: '+ 添加',
                height: 36,
                borderRadius: 9,
                fontSize: 12,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                variant: isRed
                    ? TasteButtonVariant.primary
                    : TasteButtonVariant.subtle,
                onTap: onAdd,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
