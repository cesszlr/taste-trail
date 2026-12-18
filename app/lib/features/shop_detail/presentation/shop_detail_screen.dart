import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/shop_status.dart';
import '../../../core/lbs/amap_lbs_service.dart';
import '../../../core/lbs/geo_models.dart';
import '../../../core/theme/taste_trail_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../library/data/shop_repository_provider.dart';
import '../../library/domain/shop_aggregate.dart';
import '../../log_entry/presentation/quick_log_sheet.dart';

class ShopDetailScreen extends ConsumerStatefulWidget {
  const ShopDetailScreen({super.key, required this.shopId});

  final String shopId;

  @override
  ConsumerState<ShopDetailScreen> createState() => _ShopDetailScreenState();
}

class _ShopDetailScreenState extends ConsumerState<ShopDetailScreen> {
  final TextEditingController _mustDishController = TextEditingController();
  final TextEditingController _avoidDishController = TextEditingController();
  bool _addingMustDish = false;
  bool _addingAvoidDish = false;
  bool _justCheckedIn = false;
  bool _logsExpanded = false;
  int _photoIndex = 0;

  @override
  void dispose() {
    _mustDishController.dispose();
    _avoidDishController.dispose();
    super.dispose();
  }

  Future<void> _openCheckinSheet(ShopAggregate agg) async {
    final bool isWishlist = agg.shop.status == ShopStatus.wishlist;
    final _CheckinSubmission? submission = await showModalBottomSheet<_CheckinSubmission>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: context.ttColors.bgSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (BuildContext ctx) => _CheckinModalSheet(
        shopName: agg.shop.name,
        isWishlistConversion: isWishlist,
      ),
    );
    if (submission == null || !mounted) return;

    final repo = ref.read(shopRepositoryProvider);
    if (isWishlist) {
      await repo.convertWishlistToVisited(
        agg.shop.id,
        targetStatus: submission.targetStatus,
        logNote: submission.note,
        addedMustOrder: submission.mustDish.isNotEmpty
            ? <String>[submission.mustDish]
            : const <String>[],
        addedAvoid: submission.avoidDish.isNotEmpty
            ? <String>[submission.avoidDish]
            : const <String>[],
      );
    } else {
      await repo.incrementCheckin(
        agg.shop.id,
        logNote: submission.note,
        addedMustOrder: submission.mustDish.isNotEmpty
            ? <String>[submission.mustDish]
            : const <String>[],
        addedAvoid: submission.avoidDish.isNotEmpty
            ? <String>[submission.avoidDish]
            : const <String>[],
      );
      if (mounted) {
        setState(() => _justCheckedIn = true);
      }
    }
  }

  Future<void> _openMoreActions(ShopAggregate agg) async {
    final TasteTrailColors c = context.ttColors;
    final _DetailMenuAction? action =
        await showModalBottomSheet<_DetailMenuAction>(
          context: context,
          backgroundColor: c.bgSurface,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          builder: (BuildContext sheetCtx) => SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Container(
                    width: 38,
                    height: 4,
                    decoration: BoxDecoration(
                      color: c.borderSubtle,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                  const SizedBox(height: 14),
                  _ActionTile(
                    key: const Key('detail_action_edit'),
                    label: '编辑店铺档案',
                    subtitle: '修改店名、状态、红黑榜、短评或照片',
                    textColor: c.textPrimary,
                    onTap: () =>
                        Navigator.of(sheetCtx).pop(_DetailMenuAction.edit),
                  ),
                  const SizedBox(height: 8),
                  _ActionTile(
                    key: const Key('detail_action_copy'),
                    label: '复制到其他集合',
                    subtitle: '同步关联到「我的私藏」或共享集合',
                    textColor: c.textPrimary,
                    onTap: () =>
                        Navigator.of(sheetCtx).pop(_DetailMenuAction.copy),
                  ),
                  const SizedBox(height: 8),
                  _ActionTile(
                    key: const Key('detail_action_delete'),
                    label: '删除这家店',
                    subtitle: '从当前记忆库中移除该档案',
                    textColor: c.brandCta,
                    onTap: () =>
                        Navigator.of(sheetCtx).pop(_DetailMenuAction.delete),
                  ),
                ],
              ),
            ),
          ),
        );

    if (!mounted || action == null) return;
    switch (action) {
      case _DetailMenuAction.edit:
        await showQuickLogSheet(context, editingShop: agg);
      case _DetailMenuAction.copy:
        await _showCopyToCollectionDialog(agg);
      case _DetailMenuAction.delete:
        await _confirmDeleteShop(agg);
    }
  }

  Future<void> _showCopyToCollectionDialog(ShopAggregate agg) async {
    final List<TasteCollection> allCols =
        ref.read(allCollectionsProvider).value ?? const <TasteCollection>[];
    final Set<String> existingIds = agg.collections
        .map((TasteCollection col) => col.id)
        .toSet();
    final Set<String> selectedIds = <String>{...existingIds};

    final bool? confirmed = await showTasteDialog<bool>(
      context: context,
      title: '复制到其他集合',
      contentBuilder: (BuildContext dialogCtx) => StatefulBuilder(
        builder: (BuildContext ctx, StateSetter setLocalState) => Wrap(
          spacing: TasteTrailSpacing.sm,
          runSpacing: TasteTrailSpacing.sm,
          children: allCols.map((TasteCollection col) {
            final bool isExisting = existingIds.contains(col.id);
            final bool selected = selectedIds.contains(col.id);
            return TasteChip(
              label: isExisting ? '${col.name}（已在）' : col.name,
              selected: selected,
              tone: TasteChipTone.tinted,
              onTap: isExisting
                  ? null
                  : () => setLocalState(() {
                      if (selected) {
                        selectedIds.remove(col.id);
                      } else {
                        selectedIds.add(col.id);
                      }
                    }),
            );
          }).toList(growable: false),
        ),
      ),
      actionsBuilder: (BuildContext dialogCtx) => <Widget>[
        TasteDialogCancelButton(
          onTap: () => Navigator.of(dialogCtx).pop(false),
        ),
        const SizedBox(width: TasteTrailSpacing.sm),
        TasteButton(
          label: '确认复制',
          height: 40,
          borderRadius: TasteTrailSpacing.radiusSm,
          fontSize: 13,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          onTap: () => Navigator.of(dialogCtx).pop(true),
        ),
      ],
    );

    if (confirmed != true || !mounted) return;
    final List<String> newIds = selectedIds
        .where((String id) => !existingIds.contains(id))
        .toList(growable: false);
    if (newIds.isEmpty) return;
    await ref
        .read(shopRepositoryProvider)
        .copyShopToCollections(agg.shop.id, newIds);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('已复制到 ${newIds.length} 个集合')),
      );
    }
  }

  Future<void> _confirmDeleteShop(ShopAggregate agg) async {
    final TasteTrailColors c = context.ttColors;
    final bool? confirmed = await showTasteDialog<bool>(
      context: context,
      title: '确认删除',
      contentBuilder: (BuildContext dialogCtx) => Text(
        '确定要删除「${agg.shop.name}」吗？删除后将不再出现在食迹和推荐中。',
        style: TextStyle(fontSize: 13, color: c.textSecondary, height: 1.5),
      ),
      actionsBuilder: (BuildContext dialogCtx) => <Widget>[
        TasteDialogCancelButton(
          onTap: () => Navigator.of(dialogCtx).pop(false),
        ),
        const SizedBox(width: TasteTrailSpacing.sm),
        TasteButton(
          key: const Key('confirm_delete_shop_button'),
          label: '删除',
          height: 40,
          borderRadius: TasteTrailSpacing.radiusSm,
          fontSize: 13,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          onTap: () => Navigator.of(dialogCtx).pop(true),
        ),
      ],
    );

    if (confirmed != true || !mounted) return;
    await ref.read(shopRepositoryProvider).deleteShop(agg.shop.id);
    if (mounted) {
      context.pop();
    }
  }

  Widget _buildPhotoSlide(String uri, Shop shop, TasteTrailColors c) {
    if (uri.startsWith('assets/')) {
      return Image.asset(uri, fit: BoxFit.cover);
    }
    final File file = File(uri);
    if (file.existsSync()) {
      return Image.file(file, fit: BoxFit.cover);
    }
    return Container(
      color: c.bgElevated,
      alignment: Alignment.center,
      child: Text(
        shop.name,
        style: TasteTrailTypography.serif(
          color: c.brandSecondary,
          fontSize: 22,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final TasteTrailColors c = context.ttColors;
    final AsyncValue<ShopAggregate?> detailAsync = ref.watch(
      shopDetailProvider(widget.shopId),
    );

    return Scaffold(
      backgroundColor: c.bgCanvas,
      body: detailAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (Object err, _) => Center(child: Text('加载失败：$err')),
        data: (ShopAggregate? agg) {
          if (agg == null) {
            return Center(
              child: TasteButton(
                label: '店铺不存在，返回',
                variant: TasteButtonVariant.tinted,
                onTap: () => context.pop(),
              ),
            );
          }

          final Shop shop = agg.shop;
          final List<ShopPhoto> photos = agg.photos;
          final int days = agg.daysSinceAnchor();
          final DateTime? lastVisit = shop.lastVisitedAt;
          final String dateText = shop.status == ShopStatus.wishlist
              ? '$days天前种草'
              : (lastVisit == null
                    ? '暂无打卡'
                    : '上次 ${lastVisit.month}月${lastVisit.day}日 · ${days == 0 ? '今天' : '${days}d前'}');
          final int visibleLogCount = _logsExpanded
              ? agg.logs.length
              : (agg.logs.length > 3 ? 3 : agg.logs.length);

          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                SizedBox(
                  height: 240,
                  width: double.infinity,
                  child: Stack(
                    fit: StackFit.expand,
                    children: <Widget>[
                      if (photos.isNotEmpty)
                        PageView.builder(
                          itemCount: photos.length,
                          onPageChanged: (int idx) =>
                              setState(() => _photoIndex = idx),
                          itemBuilder: (BuildContext ctx, int idx) =>
                              _buildPhotoSlide(photos[idx].uri, shop, c),
                        )
                      else
                        Container(
                          color: c.bgElevated,
                          alignment: Alignment.center,
                          child: Text(
                            shop.name,
                            style: TasteTrailTypography.serif(
                              color: c.brandSecondary,
                              fontSize: 22,
                            ),
                          ),
                        ),
                      Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        child: SafeArea(
                          bottom: false,
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(
                              TasteTrailSpacing.lg,
                              TasteTrailSpacing.sm,
                              TasteTrailSpacing.lg,
                              0,
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: <Widget>[
                                _HeroPillButton(
                                  label: '返回',
                                  textColor: c.textPrimary,
                                  onTap: () => context.pop(),
                                ),
                                Row(
                                  children: <Widget>[
                                    if (shop.latitude != null &&
                                        shop.longitude != null) ...<Widget>[
                                      _HeroPillButton(
                                        label: '导航到店',
                                        textColor: c.brandSecondary,
                                        onTap: () =>
                                            ExternalMapLauncher.openAmapNavigation(
                                              name: shop.name,
                                              point: GcjPoint(
                                                shop.latitude!,
                                                shop.longitude!,
                                              ),
                                            ),
                                      ),
                                      const SizedBox(
                                        width: TasteTrailSpacing.sm,
                                      ),
                                    ],
                                    _HeroPillButton(
                                      key: const Key('detail_more_button'),
                                      label: '更多',
                                      textColor: c.textPrimary,
                                      onTap: () => _openMoreActions(agg),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      if (photos.length > 1)
                        Positioned(
                          right: TasteTrailSpacing.lg,
                          bottom: TasteTrailSpacing.md,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.55),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: AnimatedSwitcher(
                              duration: TasteTrailMotion.resolve(
                                context,
                                const Duration(milliseconds: 140),
                              ),
                              switchInCurve: TasteTrailMotion.easeOut,
                              switchOutCurve: TasteTrailMotion.easeOut,
                              child: Text(
                                '${(_photoIndex % photos.length) + 1} / ${photos.length}',
                                key: ValueKey<int>(_photoIndex % photos.length),
                                style: TasteTrailTypography.mono(
                                  color: Colors.white,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    TasteTrailSpacing.lg,
                    TasteTrailSpacing.md,
                    TasteTrailSpacing.lg,
                    32,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: <Widget>[
                          StatusStamp(status: shop.status),
                          Text(
                            dateText,
                            style: TasteTrailTypography.mono(
                              color: c.textMuted,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: TasteTrailSpacing.sm),
                      Text(
                        shop.name,
                        style: TasteTrailTypography.serif(
                          color: c.textPrimary,
                          fontSize: 24,
                        ),
                      ),
                      const SizedBox(height: TasteTrailSpacing.xs),
                      Text(
                        <String>[
                          if (shop.area.isNotEmpty) shop.area,
                          if (shop.category.isNotEmpty) shop.category,
                          if (shop.price != null) '人均 ¥${shop.price}',
                          shop.visits > 0
                              ? '累计打卡 ${shop.visits} 次'
                              : '尚未打卡',
                        ].join(' · '),
                        style: TextStyle(fontSize: 13, color: c.textSecondary),
                      ),
                      if (shop.tags.isNotEmpty) ...<Widget>[
                        const SizedBox(height: TasteTrailSpacing.sm),
                        Wrap(
                          spacing: TasteTrailSpacing.sm,
                          runSpacing: TasteTrailSpacing.xs,
                          children: shop.tags
                              .map(
                                (String tag) => TasteChip(
                                  label: tag,
                                  tone: TasteChipTone.softTint,
                                  fontSize: 12,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 5,
                                  ),
                                ),
                              )
                              .toList(growable: false),
                        ),
                      ],
                      const SizedBox(height: TasteTrailSpacing.md),
                      TasteButton(
                        key: const Key('detail_primary_checkin_button'),
                        fullWidth: true,
                        height: 44,
                        borderRadius: TasteTrailSpacing.radiusMd,
                        label: shop.status == ShopStatus.wishlist
                            ? '吃过了 · 打卡转正'
                            : (_justCheckedIn ? '今天已打卡' : '+1 再打卡'),
                        onTap: () => _openCheckinSheet(agg),
                      ),
                      const SizedBox(height: TasteTrailSpacing.md),
                      TasteCard(
                        borderRadius: TasteTrailSpacing.radiusMd,
                        padding: const EdgeInsets.all(TasteTrailSpacing.md),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: <Widget>[
                                Text(
                                  '置顶一句话记忆',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: c.textMuted,
                                  ),
                                ),
                                Text(
                                  shop.updatedBy,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: c.textMuted,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: TasteTrailSpacing.sm),
                            Text(
                              shop.note.isEmpty ? '暂未填写短评' : '“${shop.note}”',
                              style: TasteTrailTypography.serif(
                                color: c.textPrimary,
                                fontSize: 15,
                                fontWeight: FontWeight.w500,
                                height: 1.6,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 11),
                      DishBoardPair(
                        mustOrder: shop.mustOrder,
                        avoid: shop.avoid,
                        onAddMustOrder: () => setState(
                          () => _addingMustDish = !_addingMustDish,
                        ),
                        inlineAddChild: _addingMustDish
                            ? TasteTextField(
                                key: const Key('detail_inline_must_input'),
                                controller: _mustDishController,
                                hintText: '回车添加必点菜',
                                fillColor: c.bgSurface,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 6,
                                ),
                                onSubmitted: (String value) async {
                                  await ref
                                      .read(shopRepositoryProvider)
                                      .addDish(
                                        shop.id,
                                        dishName: value,
                                        isMustOrder: true,
                                      );
                                  _mustDishController.clear();
                                  if (mounted) {
                                    setState(() => _addingMustDish = false);
                                  }
                                },
                              )
                            : null,
                        onAddAvoid: () => setState(
                          () => _addingAvoidDish = !_addingAvoidDish,
                        ),
                        inlineAvoidAddChild: _addingAvoidDish
                            ? TasteTextField(
                                key: const Key('detail_inline_avoid_input'),
                                controller: _avoidDishController,
                                hintText: '回车添加避雷菜',
                                fillColor: c.bgSurface,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 6,
                                ),
                                onSubmitted: (String value) async {
                                  await ref
                                      .read(shopRepositoryProvider)
                                      .addDish(
                                        shop.id,
                                        dishName: value,
                                        isMustOrder: false,
                                      );
                                  _avoidDishController.clear();
                                  if (mounted) {
                                    setState(() => _addingAvoidDish = false);
                                  }
                                },
                              )
                            : null,
                      ),
                      if (agg.collections.isNotEmpty) ...<Widget>[
                        const SizedBox(height: TasteTrailSpacing.md),
                        SizedBox(
                          width: double.infinity,
                          child: TasteCard(
                            borderRadius: TasteTrailSpacing.radiusMd,
                            padding: const EdgeInsets.all(TasteTrailSpacing.md),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  '所属集合',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: c.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: TasteTrailSpacing.sm),
                                Wrap(
                                  spacing: TasteTrailSpacing.sm,
                                  runSpacing: TasteTrailSpacing.sm,
                                  children: agg.collections
                                      .map(
                                        (TasteCollection col) => TasteChip(
                                          label: col.members.length > 1
                                              ? '${col.name} · ${col.members.length}人'
                                              : col.name,
                                          tone: TasteChipTone.softTint,
                                          fontSize: 12,
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 6,
                                          ),
                                        ),
                                      )
                                      .toList(growable: false),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: TasteTrailSpacing.md),
                      TasteCard(
                        borderRadius: TasteTrailSpacing.radiusMd,
                        padding: const EdgeInsets.all(TasteTrailSpacing.md),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: <Widget>[
                                Text(
                                  '打卡记录 · ${agg.logs.length}',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: c.textPrimary,
                                  ),
                                ),
                                if (agg.logs.length > 3)
                                  GestureDetector(
                                    onTap: () => setState(
                                      () => _logsExpanded = !_logsExpanded,
                                    ),
                                    behavior: HitTestBehavior.opaque,
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 4,
                                        vertical: 6,
                                      ),
                                      child: Text(
                                        _logsExpanded ? '收起' : '展开全部',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: c.brandTextOnTint,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: TasteTrailSpacing.sm),
                            if (agg.logs.isEmpty)
                              Text(
                                '打卡转正后将在此自动沉淀你的光顾流水。',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: c.textMuted,
                                ),
                              )
                            else
                              AnimatedSize(
                                duration: TasteTrailMotion.resolve(
                                  context,
                                  TasteTrailMotion.normal,
                                ),
                                curve: TasteTrailMotion.easeOut,
                                alignment: Alignment.topCenter,
                                child: Column(
                                  children: agg.logs
                                      .take(visibleLogCount)
                                      .map(
                                        (CheckinLog log) => Padding(
                                          padding: const EdgeInsets.only(
                                            bottom: TasteTrailSpacing.sm,
                                          ),
                                          child: Container(
                                            width: double.infinity,
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: TasteTrailSpacing.md,
                                              vertical: TasteTrailSpacing.sm,
                                            ),
                                            decoration: BoxDecoration(
                                              color: c.bgElevated,
                                              borderRadius:
                                                  BorderRadius.circular(
                                                TasteTrailSpacing.radiusSm,
                                              ),
                                            ),
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: <Widget>[
                                                Text(
                                                  '${log.visitedAt.month}月${log.visitedAt.day}日 · ${log.author}',
                                                  style:
                                                      TasteTrailTypography.mono(
                                                    color: c.brandTextOnTint,
                                                    fontSize: 12,
                                                  ),
                                                ),
                                                const SizedBox(height: 2),
                                                Text(
                                                  log.note,
                                                  style: TextStyle(
                                                    fontSize: 13,
                                                    color: c.textSecondary,
                                                    height: 1.45,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      )
                                      .toList(growable: false),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

enum _DetailMenuAction { edit, copy, delete }

class _CheckinSubmission {
  const _CheckinSubmission({
    required this.targetStatus,
    required this.note,
    required this.mustDish,
    required this.avoidDish,
  });

  final ShopStatus targetStatus;
  final String note;
  final String mustDish;
  final String avoidDish;
}

class _CheckinModalSheet extends StatefulWidget {
  const _CheckinModalSheet({
    required this.shopName,
    required this.isWishlistConversion,
  });

  final String shopName;
  final bool isWishlistConversion;

  @override
  State<_CheckinModalSheet> createState() => _CheckinModalSheetState();
}

class _CheckinModalSheetState extends State<_CheckinModalSheet> {
  static const List<ShopStatus> _targetOptions = <ShopStatus>[
    ShopStatus.mustRevisit,
    ShopStatus.casual,
    ShopStatus.triedOnce,
    ShopStatus.avoided,
  ];

  final TextEditingController _noteController = TextEditingController();
  final TextEditingController _mustController = TextEditingController();
  final TextEditingController _avoidController = TextEditingController();
  ShopStatus _targetStatus = ShopStatus.mustRevisit;

  @override
  void dispose() {
    _noteController.dispose();
    _mustController.dispose();
    _avoidController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final TasteTrailColors c = context.ttColors;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        18,
        14,
        18,
        MediaQuery.viewInsetsOf(context).bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Center(
            child: Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: c.borderSubtle,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            widget.isWishlistConversion
                ? '打卡转正 · ${widget.shopName}'
                : '+1 再打卡 · ${widget.shopName}',
            style: TasteTrailTypography.serif(
              color: c.textPrimary,
              fontSize: 17,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            widget.isWishlistConversion
                ? '选择这次吃完的真实评价，可直接保存或顺手补菜'
                : '将重置记忆衰减为「今天」，以下内容均为选填',
            style: TextStyle(fontSize: 12, color: c.textSecondary),
          ),
          if (widget.isWishlistConversion) ...<Widget>[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _targetOptions.map((ShopStatus st) {
                final bool active = _targetStatus == st;
                return TasteChip(
                  label: st.label,
                  selected: active,
                  tone: TasteChipTone.tinted,
                  onTap: () => setState(() => _targetStatus = st),
                );
              }).toList(growable: false),
            ),
          ],
          const SizedBox(height: 12),
          TasteTextField(
            key: const Key('checkin_note_input'),
            controller: _noteController,
            label: '本次感受',
            hintText: '如：今天汤底格外鲜，加点了一份煲仔饭',
            maxLength: 120,
          ),
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              Expanded(
                child: TasteTextField(
                  controller: _mustController,
                  label: '新增必点菜',
                  hintText: '可选填一道',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TasteTextField(
                  controller: _avoidController,
                  label: '新增避雷菜',
                  hintText: '可选填一道',
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: <Widget>[
              Expanded(
                child: TasteButton(
                  label: '取消',
                  variant: TasteButtonVariant.subtle,
                  onTap: () => Navigator.of(context).pop(),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: TasteButton(
                  key: const Key('confirm_checkin_button'),
                  label: widget.isWishlistConversion ? '确认转正并打卡' : '确认 +1 再打卡',
                  onTap: () => Navigator.of(context).pop(
                    _CheckinSubmission(
                      targetStatus: _targetStatus,
                      note: _noteController.text.trim(),
                      mustDish: _mustController.text.trim(),
                      avoidDish: _avoidController.text.trim(),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    super.key,
    required this.label,
    required this.subtitle,
    required this.textColor,
    required this.onTap,
  });

  final String label;
  final String subtitle;
  final Color textColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final TasteTrailColors c = context.ttColors;
    return TasteCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: textColor,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(fontSize: 12, color: c.textMuted),
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, size: 18, color: c.textMuted),
        ],
      ),
    );
  }
}

class _HeroPillButton extends StatelessWidget {
  const _HeroPillButton({
    super.key,
    required this.label,
    required this.textColor,
    required this.onTap,
  });

  final String label;
  final Color textColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final TasteTrailColors c = context.ttColors;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 44, minHeight: 36),
        child: Align(
          alignment: Alignment.center,
          widthFactor: 1,
          heightFactor: 1,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: c.isDark
                  ? c.bgCanvas.withValues(alpha: 0.85)
                  : c.bgCanvas.withValues(alpha: 0.92),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: c.borderSubtle),
            ),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: textColor,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
