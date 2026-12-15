import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/shop_status.dart';
import '../../../core/lbs/geo_models.dart';
import '../../../core/lbs/lbs_provider.dart';
import '../../../core/media/photo_storage_service.dart';
import '../../../core/theme/taste_trail_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../library/data/shop_repository.dart';
import '../../library/data/shop_repository_provider.dart';
import '../../library/domain/shop_aggregate.dart';
import '../data/quick_categories_provider.dart';
import '../data/quick_tags_provider.dart';

Future<void> showQuickLogSheet(
  BuildContext context, {
  String? initialCollectionId,
  ShopAggregate? editingShop,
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
    builder: (BuildContext ctx) => QuickLogSheet(
      initialCollectionId: initialCollectionId,
      editingShop: editingShop,
    ),
  );
}

class QuickLogSheet extends ConsumerStatefulWidget {
  const QuickLogSheet({
    super.key,
    this.initialCollectionId,
    this.editingShop,
  });

  final String? initialCollectionId;
  final ShopAggregate? editingShop;

  @override
  ConsumerState<QuickLogSheet> createState() => _QuickLogSheetState();
}

class _QuickLogSheetState extends ConsumerState<QuickLogSheet> {
  static const int _maxPhotos = 3;
  static const int _quickTagPreviewCount = 5;
  static const List<ShopStatus> _statusOrder = <ShopStatus>[
    ShopStatus.mustRevisit,
    ShopStatus.casual,
    ShopStatus.avoided,
    ShopStatus.wishlist,
  ];

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _areaController = TextEditingController();
  final TextEditingController _newCategoryController = TextEditingController();
  final FocusNode _newCategoryFocusNode = FocusNode();
  final TextEditingController _newTagController = TextEditingController();
  final FocusNode _newTagFocusNode = FocusNode();
  final TextEditingController _mustController = TextEditingController();
  final TextEditingController _avoidController = TextEditingController();
  final TextEditingController _priceController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();

  final List<String> _selectedTags = <String>[];
  final List<String> _mustDishes = <String>[];
  final List<String> _avoidDishes = <String>[];
  final List<String> _photoUris = <String>[];

  ShopAggregate? _editingShop;
  late String _category;
  bool _categoryTouched = false;
  bool _addingCategory = false;
  bool _managingCategories = false;
  bool _addingTag = false;
  bool _managingTags = false;
  bool _showOptionalFields = false;
  ShopStatus _status = ShopStatus.mustRevisit;
  late Set<String> _selectedCollectionIds;

  List<NearbyPoi> _nearbyPois = const <NearbyPoi>[];
  NearbyPoi? _matchedPoi;
  GcjPoint? _currentPoint;
  double? _latitude;
  double? _longitude;
  String? _poiId;
  String? _address;
  String? _poiNotice;

  bool _locating = false;
  bool _searchingPoi = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final List<String> initialCategories = ref.read(quickCategoriesProvider);
    _category = initialCategories.isNotEmpty ? initialCategories.first : '';
    _selectedCollectionIds = <String>{
      widget.initialCollectionId ?? 'col-private',
    };

    if (widget.editingShop != null) {
      _showOptionalFields = true;
      _applyShopToForm(widget.editingShop!);
    } else {
      _tryLocateNearby();
    }
  }

  void _applyShopToForm(ShopAggregate agg) {
    final Shop shop = agg.shop;
    _editingShop = agg;
    _nameController.text = shop.name;
    _areaController.text = shop.area;
    _category = shop.category;
    _categoryTouched = shop.category.isNotEmpty;
    _status = shop.status;
    _priceController.text = shop.price != null ? '${shop.price}' : '';
    _noteController.text = shop.note;
    _mustDishes
      ..clear()
      ..addAll(shop.mustOrder);
    _avoidDishes
      ..clear()
      ..addAll(shop.avoid);
    _selectedTags
      ..clear()
      ..addAll(shop.tags);
    _photoUris
      ..clear()
      ..addAll(agg.photos.map((ShopPhoto p) => p.uri));
    _selectedCollectionIds = agg.collections.isNotEmpty
        ? agg.collections.map((TasteCollection c) => c.id).toSet()
        : <String>{'col-private'};
    _latitude = shop.latitude;
    _longitude = shop.longitude;
    _poiId = shop.poiId;
    _address = shop.address;
    _matchedPoi = null;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _areaController.dispose();
    _newCategoryController.dispose();
    _newCategoryFocusNode.dispose();
    _newTagController.dispose();
    _newTagFocusNode.dispose();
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
    _currentPoint = point;
    if (point != null) {
      final List<NearbyPoi> pois = await lbs.searchAroundPois(
        point,
        radiusMeters: 200,
      );
      if (mounted && pois.isNotEmpty) {
        setState(() {
          _nearbyPois = pois.take(8).toList(growable: false);
          if (_nameController.text.trim().isEmpty) {
            _selectPoi(_nearbyPois.first, overwriteName: true);
          }
        });
      }
    }
    if (mounted) {
      setState(() => _locating = false);
    }
  }

  Future<void> _searchPoisByKeyword() async {
    final String keyword = _nameController.text.trim();
    if (keyword.isEmpty || _searchingPoi) return;
    setState(() {
      _searchingPoi = true;
      _poiNotice = null;
    });
    final lbs = ref.read(lbsServiceProvider);
    final List<NearbyPoi> pois = await lbs.searchKeywordPois(
      keyword,
      center: _currentPoint,
    );
    if (!mounted) return;
    setState(() {
      _searchingPoi = false;
      _nearbyPois = pois.take(8).toList(growable: false);
      if (_nearbyPois.isEmpty) {
        _poiNotice = '未搜到匹配餐馆，可直接手动输入保存';
      }
    });
  }

  void _selectPoi(NearbyPoi poi, {bool overwriteName = true}) {
    _matchedPoi = poi;
    _poiNotice = null;
    if (overwriteName) {
      _nameController.text = poi.name;
    }
    if (poi.businessArea.isNotEmpty) {
      _areaController.text = poi.businessArea;
    }
    if (!_categoryTouched && poi.category.isNotEmpty) {
      _category = poi.category;
    }
    if (poi.price != null && _priceController.text.isEmpty) {
      _priceController.text = '${poi.price}';
    }
    _latitude = poi.point.latitude;
    _longitude = poi.point.longitude;
    _poiId = poi.id.isNotEmpty ? poi.id : null;
    _address = poi.address.isNotEmpty ? poi.address : null;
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

  void _toggleTag(String tag) {
    setState(() {
      if (_selectedTags.contains(tag)) {
        _selectedTags.remove(tag);
      } else {
        _selectedTags.add(tag);
      }
    });
  }

  Future<void> _deleteTag(String tag, List<String> savedTags) async {
    if (savedTags.contains(tag)) {
      await ref.read(quickTagsProvider.notifier).removeTag(tag);
      if (!mounted) return;
    }
    setState(() {
      _selectedTags.remove(tag);
    });
  }

  Future<void> _submitNewTag() async {
    final String name = _newTagController.text.trim();
    if (name.isEmpty) return;
    await ref.read(quickTagsProvider.notifier).addTag(name);
    if (!mounted) return;
    setState(() {
      if (!_selectedTags.contains(name)) {
        _selectedTags.add(name);
      }
      _addingTag = false;
      _newTagController.clear();
    });
  }

  void _toggleCollection(String colId) {
    setState(() {
      if (_selectedCollectionIds.contains(colId)) {
        if (_selectedCollectionIds.length > 1) {
          _selectedCollectionIds.remove(colId);
        }
      } else {
        _selectedCollectionIds.add(colId);
      }
    });
  }

  Future<void> _pickPhotoFromCamera() async {
    if (_photoUris.length >= _maxPhotos) return;
    final String? path =
        await ref.read(photoStorageServiceProvider).pickFromCamera();
    if (!mounted || path == null || path.isEmpty) return;
    setState(() {
      if (_photoUris.length < _maxPhotos && !_photoUris.contains(path)) {
        _photoUris.add(path);
      }
    });
  }

  Future<void> _pickPhotosFromGallery() async {
    final int remaining = _maxPhotos - _photoUris.length;
    if (remaining <= 0) return;
    final List<String> paths = await ref
        .read(photoStorageServiceProvider)
        .pickFromGallery(maxCount: remaining);
    if (!mounted || paths.isEmpty) return;
    setState(() {
      for (final String p in paths) {
        if (_photoUris.length < _maxPhotos && !_photoUris.contains(p)) {
          _photoUris.add(p);
        }
      }
    });
  }

  void _removePhoto(int index) {
    setState(() {
      _photoUris.removeAt(index);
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

    final ShopRepository repo = ref.read(shopRepositoryProvider);
    final List<String> colIds = _selectedCollectionIds.toList(growable: false);

    if (_editingShop == null) {
      final ShopAggregate? duplicate = await repo.findDuplicateInCollections(
        name: name,
        poiId: _poiId,
        collectionIds: colIds,
      );
      if (duplicate != null && mounted) {
        setState(() => _saving = false);
        final _DuplicateAction? action = await _showDuplicateDialog(duplicate);
        if (!mounted || action == null || action == _DuplicateAction.cancel) {
          return;
        }
        if (action == _DuplicateAction.checkin) {
          await repo.incrementCheckin(
            duplicate.shop.id,
            logNote: _noteController.text.trim(),
            addedMustOrder: _collectDishes(_mustDishes, _mustController.text),
            addedAvoid: _collectDishes(_avoidDishes, _avoidController.text),
          );
          if (mounted) Navigator.of(context).pop();
          return;
        }
        if (action == _DuplicateAction.edit) {
          setState(() => _applyShopToForm(duplicate));
          return;
        }
      }
    }

    final NewShopInput input = NewShopInput(
      name: name,
      area: _areaController.text.trim(),
      category: _category,
      price: int.tryParse(_priceController.text.trim()),
      status: _status,
      collectionIds: colIds,
      latitude: _latitude,
      longitude: _longitude,
      poiId: _poiId,
      address: _address,
      mustOrder: _collectDishes(_mustDishes, _mustController.text),
      avoid: _collectDishes(_avoidDishes, _avoidController.text),
      tags: List<String>.unmodifiable(_selectedTags),
      note: _noteController.text.trim(),
      photoUris: List<String>.unmodifiable(_photoUris),
    );

    if (_editingShop != null) {
      await repo.updateShop(_editingShop!.shop.id, input);
    } else {
      await repo.createShop(input);
    }

    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  Future<_DuplicateAction?> _showDuplicateDialog(ShopAggregate duplicate) {
    final TasteTrailColors c = context.ttColors;
    return showDialog<_DuplicateAction>(
      context: context,
      builder: (BuildContext dialogCtx) => AlertDialog(
        backgroundColor: c.bgSurface,
        title: Text(
          '该店已在集合中',
          style: TasteTrailTypography.serif(
            color: c.textPrimary,
            fontSize: 17,
          ),
        ),
        content: Text(
          '「${duplicate.shop.name}」已存在于所选集合中，避免重复建档，可直接 +1 再打卡或进入编辑。',
          style: TextStyle(fontSize: 13, color: c.textSecondary, height: 1.5),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () =>
                Navigator.of(dialogCtx).pop(_DuplicateAction.cancel),
            child: Text('取消', style: TextStyle(color: c.textMuted)),
          ),
          TasteButton(
            label: '进入编辑',
            variant: TasteButtonVariant.tinted,
            height: 34,
            onTap: () => Navigator.of(dialogCtx).pop(_DuplicateAction.edit),
          ),
          TasteButton(
            label: '直接 +1 再打卡',
            height: 34,
            onTap: () => Navigator.of(dialogCtx).pop(_DuplicateAction.checkin),
          ),
        ],
      ),
    );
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
    final List<String> savedTags = ref.watch(quickTagsProvider);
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
    final List<String> displayTags = <String>[
      ...savedTags,
      ..._selectedTags.where((String t) => !savedTags.contains(t)),
    ];
    final List<String> quickTagPrefix = savedTags
        .take(_quickTagPreviewCount)
        .toList(growable: false);
    final List<String> previewTags = <String>[
      ...quickTagPrefix,
      ..._selectedTags.where((String t) => !quickTagPrefix.contains(t)),
    ];
    final double sheetHeight = MediaQuery.sizeOf(context).height * 0.86;
    final bool isEditing = _editingShop != null;

    return SizedBox(
      height: sheetHeight,
      child: Column(
        children: <Widget>[
          const SizedBox(height: TasteTrailSpacing.sm),
          Container(
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: c.borderSubtle,
              borderRadius: BorderRadius.circular(99),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              TasteTrailSpacing.lg,
              TasteTrailSpacing.sm,
              TasteTrailSpacing.lg,
              TasteTrailSpacing.sm,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                GestureDetector(
                  onTap: () => Navigator.of(context).pop(),
                  behavior: HitTestBehavior.opaque,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minWidth: 44,
                      minHeight: 40,
                    ),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        '取消',
                        style: TextStyle(fontSize: 14, color: c.textMuted),
                      ),
                    ),
                  ),
                ),
                Text(
                  isEditing ? '编辑店铺' : '记一家',
                  style: TasteTrailTypography.serif(
                    color: c.textPrimary,
                    fontSize: 17,
                  ),
                ),
                TasteButton(
                  key: const Key('quick_log_save_button'),
                  label: _saving ? '保存中' : '保存',
                  height: 36,
                  borderRadius: 999,
                  fontSize: 13,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  onTap: _saving ? null : _save,
                ),
              ],
            ),
          ),
          Divider(height: 1, color: c.borderSubtle),
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                TasteTrailSpacing.lg,
                TasteTrailSpacing.md,
                TasteTrailSpacing.lg,
                MediaQuery.viewInsetsOf(context).bottom + TasteTrailSpacing.xxl,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    isEditing
                        ? '修改档案'
                        : (_locating
                              ? '正在匹配附近餐馆…'
                              : (_matchedPoi != null
                                    ? '已匹配附近餐馆'
                                    : '基本信息')),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: c.brandTextOnTint,
                    ),
                  ),
                  const SizedBox(height: TasteTrailSpacing.sm),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: <Widget>[
                      Expanded(
                        child: TasteTextField(
                          key: const Key('shop_name_input'),
                          controller: _nameController,
                          hintText: '输入店名或小摊名',
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: TasteTrailSpacing.md,
                            vertical: TasteTrailSpacing.md,
                          ),
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: c.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: TasteTrailSpacing.sm),
                      TasteButton(
                        key: const Key('poi_search_button'),
                        label: _searchingPoi ? '搜索中' : '搜店',
                        variant: TasteButtonVariant.tinted,
                        height: 44,
                        borderRadius: TasteTrailSpacing.radiusSm,
                        fontSize: 13,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        onTap: _searchingPoi ? null : _searchPoisByKeyword,
                      ),
                    ],
                  ),
                  if (_nearbyPois.isNotEmpty) ...<Widget>[
                    const SizedBox(height: TasteTrailSpacing.sm),
                    Text(
                      '附近餐馆',
                      style: TextStyle(fontSize: 12, color: c.textMuted),
                    ),
                    const SizedBox(height: TasteTrailSpacing.sm),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      clipBehavior: Clip.none,
                      child: Row(
                        children: _nearbyPois.map((NearbyPoi poi) {
                          final bool selected =
                              _poiId != null && _poiId == poi.id;
                          final String distLabel = poi.distanceMeters != null
                              ? ' · ${poi.distanceMeters!.round()}m'
                              : '';
                          return Padding(
                            padding: const EdgeInsets.only(
                              right: TasteTrailSpacing.sm,
                            ),
                            child: TasteChip(
                              label: '${poi.name}$distLabel',
                              selected: selected,
                              tone: TasteChipTone.tinted,
                              fontSize: 12,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              onTap: () => setState(() => _selectPoi(poi)),
                            ),
                          );
                        }).toList(growable: false),
                      ),
                    ),
                  ] else if (_poiNotice != null) ...<Widget>[
                    const SizedBox(height: TasteTrailSpacing.sm),
                    Text(
                      _poiNotice!,
                      style: TextStyle(fontSize: 12, color: c.textMuted),
                    ),
                  ],
                  const SizedBox(height: TasteTrailSpacing.lg),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Text(
                        '品类',
                        style: TextStyle(fontSize: 12, color: c.textMuted),
                      ),
                      GestureDetector(
                        key: const Key('manage_categories_button'),
                        onTap: () => setState(
                          () => _managingCategories = !_managingCategories,
                        ),
                        behavior: HitTestBehavior.opaque,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 4,
                          ),
                          child: Text(
                            _managingCategories ? '完成' : '管理',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: _managingCategories
                                  ? c.brandTextOnTint
                                  : c.textMuted,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: TasteTrailSpacing.sm),
                  Wrap(
                    spacing: TasteTrailSpacing.sm,
                    runSpacing: TasteTrailSpacing.sm,
                    children: <Widget>[
                      ...displayCategories.map((String cat) {
                        return TasteChip(
                          label: cat,
                          selected: _category == cat,
                          tone: TasteChipTone.tinted,
                          padding: _managingCategories
                              ? const EdgeInsets.fromLTRB(12, 6, 6, 6)
                              : const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                          onTap: () => _selectCategory(cat),
                          onDelete: _managingCategories
                              ? () => _deleteCategory(cat, savedCategories)
                              : null,
                        );
                      }),
                      TasteChip(
                        key: const Key('add_category_chip'),
                        label: _addingCategory ? '收起' : '+ 新增',
                        selected: _addingCategory,
                        tone: TasteChipTone.tinted,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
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
                    const SizedBox(height: TasteTrailSpacing.sm),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: TasteTextField(
                            key: const Key('new_category_input'),
                            controller: _newCategoryController,
                            focusNode: _newCategoryFocusNode,
                            hintText: '输入新品类，如云贵菜',
                            onSubmitted: (_) => _submitNewCategory(),
                          ),
                        ),
                        const SizedBox(width: TasteTrailSpacing.sm),
                        TasteButton(
                          key: const Key('confirm_add_category_button'),
                          label: '添加',
                          height: 40,
                          borderRadius: TasteTrailSpacing.radiusSm,
                          fontSize: 13,
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          onTap: _submitNewCategory,
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: TasteTrailSpacing.lg),
                  Text(
                    '状态',
                    style: TextStyle(fontSize: 12, color: c.textMuted),
                  ),
                  const SizedBox(height: TasteTrailSpacing.sm),
                  Row(
                    children: List<Widget>.generate(_statusOrder.length, (
                      int i,
                    ) {
                      final ShopStatus st = _statusOrder[i];
                      final bool active = _status == st;
                      final (Color bg, Color fg, Color? border) = active
                          ? switch (st) {
                              ShopStatus.mustRevisit => (
                                c.brandCta,
                                Colors.white,
                                null,
                              ),
                              ShopStatus.casual => (
                                c.brandSecondary,
                                Colors.white,
                                null,
                              ),
                              ShopStatus.wishlist => (
                                c.brandTint,
                                c.brandTextOnTint,
                                c.brandPrimary,
                              ),
                              ShopStatus.avoided => (
                                c.textSecondary,
                                Colors.white,
                                null,
                              ),
                            }
                          : (c.bgElevated, c.textSecondary, null);
                      return Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(
                            left: i == 0 ? 0 : TasteTrailSpacing.sm,
                          ),
                          child: GestureDetector(
                            onTap: () => setState(() => _status = st),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: bg,
                                borderRadius: BorderRadius.circular(
                                  TasteTrailSpacing.radiusSm,
                                ),
                                border: border != null
                                    ? Border.all(color: border, width: 1)
                                    : null,
                              ),
                              child: Text(
                                st.compactLabel,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: fg,
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                  if (collections.isNotEmpty) ...<Widget>[
                    const SizedBox(height: TasteTrailSpacing.lg),
                    Text(
                      '所属集合',
                      style: TextStyle(fontSize: 12, color: c.textMuted),
                    ),
                    const SizedBox(height: TasteTrailSpacing.sm),
                    Wrap(
                      spacing: TasteTrailSpacing.sm,
                      runSpacing: TasteTrailSpacing.sm,
                      children: collections
                          .map((TasteCollection col) {
                            return TasteChip(
                              label: col.name,
                              selected: _selectedCollectionIds.contains(col.id),
                              tone: TasteChipTone.tinted,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              onTap: () => _toggleCollection(col.id),
                            );
                          })
                          .toList(growable: false),
                    ),
                  ],
                  if (!_showOptionalFields) ...<Widget>[
                    const SizedBox(height: TasteTrailSpacing.lg),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        Text(
                          _selectedTags.isEmpty
                              ? '标签 · 选填'
                              : '标签 · 选填（已选 ${_selectedTags.length}）',
                          style: TextStyle(fontSize: 12, color: c.textMuted),
                        ),
                        GestureDetector(
                          key: const Key('expand_tags_button'),
                          onTap: () =>
                              setState(() => _showOptionalFields = true),
                          behavior: HitTestBehavior.opaque,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 4,
                            ),
                            child: Text(
                              '全部 / 管理',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: c.textMuted,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: TasteTrailSpacing.sm),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      clipBehavior: Clip.none,
                      child: Row(
                        children: <Widget>[
                          ...previewTags.map((String tag) {
                            return Padding(
                              padding: const EdgeInsets.only(
                                right: TasteTrailSpacing.sm,
                              ),
                              child: TasteChip(
                                label: tag,
                                selected: _selectedTags.contains(tag),
                                tone: TasteChipTone.tinted,
                                onTap: () => _toggleTag(tag),
                              ),
                            );
                          }),
                          TasteChip(
                            key: const Key('quick_tags_more_chip'),
                            label: '+ 更多',
                            selected: false,
                            tone: TasteChipTone.tinted,
                            onTap: () =>
                                setState(() => _showOptionalFields = true),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: TasteTrailSpacing.lg),
                  Divider(height: 1, color: c.borderSubtle),
                  const SizedBox(height: TasteTrailSpacing.sm),
                  GestureDetector(
                    key: const Key('toggle_optional_fields_button'),
                    onTap: () => setState(
                      () => _showOptionalFields = !_showOptionalFields,
                    ),
                    behavior: HitTestBehavior.opaque,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: TasteTrailSpacing.sm,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: <Widget>[
                          Text(
                            '更多记忆 · 选填',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: c.textPrimary,
                            ),
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Text(
                                _showOptionalFields ? '收起' : '全部标签、红黑榜、人均与照片',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: c.textMuted,
                                ),
                              ),
                              const SizedBox(width: 2),
                              Icon(
                                _showOptionalFields
                                    ? Icons.expand_less_rounded
                                    : Icons.expand_more_rounded,
                                size: 18,
                                color: c.textMuted,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (_showOptionalFields) ...<Widget>[
                    const SizedBox(height: TasteTrailSpacing.sm),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        Text(
                          _selectedTags.isEmpty
                              ? '标签 · 多选'
                              : '标签 · 多选（已选 ${_selectedTags.length}）',
                          style: TextStyle(fontSize: 12, color: c.textMuted),
                        ),
                        GestureDetector(
                          key: const Key('manage_tags_button'),
                          onTap: () =>
                              setState(() => _managingTags = !_managingTags),
                          behavior: HitTestBehavior.opaque,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 4,
                            ),
                            child: Text(
                              _managingTags ? '完成' : '管理',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: _managingTags
                                    ? c.brandTextOnTint
                                    : c.textMuted,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: TasteTrailSpacing.sm),
                    Wrap(
                      spacing: TasteTrailSpacing.sm,
                      runSpacing: TasteTrailSpacing.sm,
                      children: <Widget>[
                        ...displayTags.map((String tag) {
                          return TasteChip(
                            label: tag,
                            selected: _selectedTags.contains(tag),
                            tone: TasteChipTone.tinted,
                            padding: _managingTags
                                ? const EdgeInsets.fromLTRB(12, 6, 6, 6)
                                : const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                            onTap: () => _toggleTag(tag),
                            onDelete: _managingTags
                                ? () => _deleteTag(tag, savedTags)
                                : null,
                          );
                        }),
                        TasteChip(
                          key: const Key('add_tag_chip'),
                          label: _addingTag ? '收起' : '+ 新增',
                          selected: _addingTag,
                          tone: TasteChipTone.tinted,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          onTap: () {
                            setState(() {
                              _addingTag = !_addingTag;
                            });
                            if (_addingTag) {
                              _newTagFocusNode.requestFocus();
                            }
                          },
                        ),
                      ],
                    ),
                    if (_addingTag) ...<Widget>[
                      const SizedBox(height: TasteTrailSpacing.sm),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: TasteTextField(
                              key: const Key('new_tag_input'),
                              controller: _newTagController,
                              focusNode: _newTagFocusNode,
                              hintText: '输入新标签，如停车方便',
                              onSubmitted: (_) => _submitNewTag(),
                            ),
                          ),
                          const SizedBox(width: TasteTrailSpacing.sm),
                          TasteButton(
                            key: const Key('confirm_add_tag_button'),
                            label: '添加',
                            height: 40,
                            borderRadius: TasteTrailSpacing.radiusSm,
                            fontSize: 13,
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            onTap: _submitNewTag,
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: TasteTrailSpacing.md),
                    _DishListEditor(
                      title: '必点菜',
                      hintText: '如：大排拌面',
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
                    const SizedBox(height: TasteTrailSpacing.md),
                    _DishListEditor(
                      title: '避雷菜',
                      hintText: '如：冰镇芥兰',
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
                    const SizedBox(height: TasteTrailSpacing.md),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: TasteTextField(
                            controller: _areaController,
                            label: '商圈',
                            hintText: '如：静安寺',
                          ),
                        ),
                        const SizedBox(width: TasteTrailSpacing.sm),
                        SizedBox(
                          width: 100,
                          child: TasteTextField(
                            controller: _priceController,
                            label: '人均 ¥',
                            hintText: '58',
                            keyboardType: TextInputType.number,
                            style: TasteTrailTypography.mono(
                              color: c.textPrimary,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: TasteTrailSpacing.md),
                    TasteTextField(
                      controller: _noteController,
                      label: '短评',
                      hintText: '一句话真实感受…',
                      maxLength: 120,
                    ),
                    const SizedBox(height: TasteTrailSpacing.md),
                    Container(
                      padding: const EdgeInsets.all(TasteTrailSpacing.md),
                      decoration: BoxDecoration(
                        color: c.bgElevated,
                        borderRadius: BorderRadius.circular(
                          TasteTrailSpacing.radiusMd,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: <Widget>[
                              Text(
                                '照片  ${_photoUris.length}/$_maxPhotos',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: c.textSecondary,
                                ),
                              ),
                              Row(
                                children: <Widget>[
                                  TasteButton(
                                    key: const Key('photo_camera_button'),
                                    label: '拍照',
                                    variant: TasteButtonVariant.tinted,
                                    height: 36,
                                    borderRadius: TasteTrailSpacing.radiusSm,
                                    fontSize: 12,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                    ),
                                    onTap: _photoUris.length >= _maxPhotos
                                        ? null
                                        : _pickPhotoFromCamera,
                                  ),
                                  const SizedBox(width: TasteTrailSpacing.sm),
                                  TasteButton(
                                    key: const Key('photo_gallery_button'),
                                    label: '相册',
                                    variant: TasteButtonVariant.tinted,
                                    height: 36,
                                    borderRadius: TasteTrailSpacing.radiusSm,
                                    fontSize: 12,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                    ),
                                    onTap: _photoUris.length >= _maxPhotos
                                        ? null
                                        : _pickPhotosFromGallery,
                                  ),
                                ],
                              ),
                            ],
                          ),
                          if (_photoUris.isNotEmpty) ...<Widget>[
                            const SizedBox(height: TasteTrailSpacing.md),
                            Wrap(
                              spacing: TasteTrailSpacing.sm,
                              runSpacing: TasteTrailSpacing.sm,
                              children: List<Widget>.generate(
                                _photoUris.length,
                                (int i) => Stack(
                                  children: <Widget>[
                                    TasteShopThumbnail(
                                      uri: _photoUris[i],
                                      fallbackName: _nameController.text,
                                      category: _category,
                                      size: 68,
                                      borderRadius: TasteTrailSpacing.radiusSm,
                                    ),
                                    if (i == 0)
                                      Positioned(
                                        left: 4,
                                        bottom: 4,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 5,
                                          vertical: 1,
                                        ),
                                        decoration: BoxDecoration(
                                          color: c.brandCta,
                                          borderRadius: BorderRadius.circular(
                                            4,
                                          ),
                                        ),
                                        child: const Text(
                                          '封面',
                                          style: TextStyle(
                                            fontSize: 9,
                                            fontWeight: FontWeight.w700,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                    ),
                                  Positioned(
                                    right: 2,
                                    top: 2,
                                    child: GestureDetector(
                                      key: Key('remove_photo_$i'),
                                      onTap: () => _removePhoto(i),
                                      behavior: HitTestBehavior.opaque,
                                      child: Container(
                                        width: 18,
                                        height: 18,
                                        decoration: BoxDecoration(
                                          color: Colors.black.withValues(
                                            alpha: 0.65,
                                          ),
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(
                                          Icons.close_rounded,
                                          size: 12,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

enum _DuplicateAction { checkin, edit, cancel }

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
                  fontSize: 12,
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
