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

class ShopDetailScreen extends ConsumerStatefulWidget {
  const ShopDetailScreen({super.key, required this.shopId});

  final String shopId;

  @override
  ConsumerState<ShopDetailScreen> createState() => _ShopDetailScreenState();
}

class _ShopDetailScreenState extends ConsumerState<ShopDetailScreen> {
  final TextEditingController _dishController = TextEditingController();
  bool _addingDish = false;
  bool _justCheckedIn = false;

  @override
  void dispose() {
    _dishController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final TasteTrailColors c = context.ttColors;
    final AsyncValue<ShopAggregate?> detailAsync =
        ref.watch(shopDetailProvider(widget.shopId));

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
          final String? cover = agg.coverPhotoUri;
          final int days = agg.daysSinceAnchor();
          final DateTime? lastVisit = shop.lastVisitedAt;
          final String dateText = shop.status == ShopStatus.wishlist
              ? '$days天前种草'
              : (lastVisit == null
                  ? '暂无打卡'
                  : '上次 ${lastVisit.month}月${lastVisit.day}日 · ${days == 0 ? '今天' : '${days}d前'}');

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
                      if (cover != null && cover.startsWith('assets/'))
                        Image.asset(cover, fit: BoxFit.cover)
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
                      SafeArea(
                        bottom: false,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              _HeroPillButton(
                                label: '返回',
                                textColor: c.textPrimary,
                                onTap: () => context.pop(),
                              ),
                              if (shop.latitude != null &&
                                  shop.longitude != null)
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
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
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
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        shop.name,
                        style: TasteTrailTypography.serif(
                          color: c.textPrimary,
                          fontSize: 23,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        <String>[
                          if (shop.area.isNotEmpty) shop.area,
                          if (shop.category.isNotEmpty) shop.category,
                          if (shop.price != null) '人均 ¥${shop.price}',
                          shop.visits > 0
                              ? '累计打卡 ${shop.visits} 次'
                              : '尚未打卡',
                        ].join(' · '),
                        style: TextStyle(fontSize: 12, color: c.textSecondary),
                      ),
                      const SizedBox(height: 13),
                      TasteButton(
                        fullWidth: true,
                        height: 42,
                        borderRadius: 12,
                        label: shop.status == ShopStatus.wishlist
                            ? '吃过了 · 一键打卡转正为「必二刷」'
                            : (_justCheckedIn
                                ? '已 +1 再打卡（衰减刻度已重置为今天）'
                                : '+1 再打卡（刷新距上次天数）'),
                        onTap: () async {
                          final repo = ref.read(shopRepositoryProvider);
                          if (shop.status == ShopStatus.wishlist) {
                            await repo.convertWishlistToVisited(
                              shop.id,
                              targetStatus: ShopStatus.mustRevisit,
                            );
                          } else {
                            await repo.incrementCheckin(shop.id);
                            if (mounted) {
                              setState(() => _justCheckedIn = true);
                            }
                          }
                        },
                      ),
                      const SizedBox(height: 12),
                      TasteCard(
                        borderRadius: 14,
                        padding: const EdgeInsets.all(13),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: <Widget>[
                                Text(
                                  '置顶一句话记忆',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: c.textMuted,
                                  ),
                                ),
                                Text(
                                  shop.updatedBy,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: c.textMuted,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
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
                        onAddMustOrder: () =>
                            setState(() => _addingDish = !_addingDish),
                        inlineAddChild: _addingDish
                            ? TasteTextField(
                                controller: _dishController,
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
                                  _dishController.clear();
                                  if (mounted) {
                                    setState(() => _addingDish = false);
                                  }
                                },
                              )
                            : null,
                      ),
                      const SizedBox(height: 11),
                      TasteCard(
                        borderRadius: 14,
                        padding: const EdgeInsets.all(13),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              '轻量打卡流水（共 ${agg.logs.length} 条）',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: c.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 8),
                            if (agg.logs.isEmpty)
                              Text(
                                '打卡转正后将在此自动沉淀你的光顾流水。',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: c.textMuted,
                                ),
                              )
                            else
                              ...agg.logs.map(
                                (CheckinLog log) => Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: c.bgElevated,
                                      borderRadius: BorderRadius.circular(9),
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: <Widget>[
                                        Text(
                                          '${log.visitedAt.month}月${log.visitedAt.day}日 · ${log.author}',
                                          style: TasteTrailTypography.mono(
                                            color: c.brandPrimary,
                                            fontSize: 10,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          log.note,
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: c.textSecondary,
                                            height: 1.45,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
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

class _HeroPillButton extends StatelessWidget {
  const _HeroPillButton({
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
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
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
    );
  }
}
