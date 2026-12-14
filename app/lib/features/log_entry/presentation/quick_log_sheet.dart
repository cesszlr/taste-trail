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
    builder: (BuildContext ctx) => QuickLogSheet(
      initialCollectionId: initialCollectionId,
    ),
  );
}

class QuickLogSheet extends ConsumerStatefulWidget {
  const QuickLogSheet({super.key, this.initialCollectionId});

  final String? initialCollectionId;

  @override
  ConsumerState<QuickLogSheet> createState() => _QuickLogSheetState();
}

class _QuickLogSheetState extends ConsumerState<QuickLogSheet> {
  static const List<String> _quickCategories = <String>[
    '本帮面馆',
    '粤菜砂锅',
    '潮汕火锅',
    '日式烧鸟',
    '咖啡甜品',
  ];

  static const List<ShopStatus> _statusOrder = <ShopStatus>[
    ShopStatus.mustRevisit,
    ShopStatus.casual,
    ShopStatus.avoided,
    ShopStatus.wishlist,
  ];

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _mustController = TextEditingController();
  final TextEditingController _avoidController = TextEditingController();
  final TextEditingController _priceController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();

  String _category = _quickCategories.first;
  ShopStatus _status = ShopStatus.mustRevisit;
  late String _collectionId = widget.initialCollectionId ?? 'col-private';
  NearbyPoi? _matchedPoi;
  bool _locating = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _tryLocateNearby();
  }

  @override
  void dispose() {
    _nameController.dispose();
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
          if (first.category.isNotEmpty) {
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

  Future<void> _save() async {
    final String name = _nameController.text.trim();
    if (name.isEmpty || _saving) return;
    setState(() => _saving = true);

    await ref.read(shopRepositoryProvider).createShop(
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
            mustOrder: _splitItems(_mustController.text),
            avoid: _splitItems(_avoidController.text),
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
                    '品类（自动带出，可点选修改）',
                    style: TextStyle(fontSize: 11, color: c.textMuted),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: _quickCategories.map((String cat) {
                      return TasteChip(
                        label: cat,
                        selected: _category == cat,
                        tone: TasteChipTone.tinted,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        onTap: () => setState(() => _category = cat),
                      );
                    }).toList(growable: false),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    '状态四选一（含先存想去）',
                    style: TextStyle(fontSize: 11, color: c.textMuted),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: List<Widget>.generate(_statusOrder.length, (int i) {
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
                                  color: active ? Colors.white : c.textSecondary,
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
                      children: collections.map((TasteCollection col) {
                        return TasteChip(
                          label: col.name,
                          selected: _collectionId == col.id,
                          tone: TasteChipTone.tinted,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          onTap: () => setState(() => _collectionId = col.id),
                        );
                      }).toList(growable: false),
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
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: TasteTextField(
                          controller: _mustController,
                          label: '红榜必点菜',
                          labelColor: c.brandPrimary,
                          hintText: '如：大排拌面',
                          fillColor: c.brandTint,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TasteTextField(
                          controller: _avoidController,
                          label: '黑榜避雷菜',
                          hintText: '没有可留空',
                        ),
                      ),
                    ],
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
