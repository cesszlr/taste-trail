import 'package:material_ui/material_ui.dart';

import '../../features/library/domain/shop_aggregate.dart';
import '../database/app_database.dart';
import '../database/shop_status.dart';
import '../theme/taste_trail_theme.dart';
import 'decay_bar.dart';
import 'status_stamp.dart';
import 'taste_card.dart';
import 'taste_chip.dart';
import 'taste_press_scale.dart';
import 'taste_shop_thumbnail.dart';

/// High-density shop memory card matching `preview-light.png` & `preview-dark.png`.
class ShopSummaryCard extends StatelessWidget {
  const ShopSummaryCard({
    super.key,
    required this.aggregate,
    required this.onTap,
    this.distanceLabel,
    this.footerTrailing,
  });

  final ShopAggregate aggregate;
  final VoidCallback onTap;
  final String? distanceLabel;
  final Widget? footerTrailing;

  @override
  Widget build(BuildContext context) {
    final TasteTrailColors c = context.ttColors;
    final Shop shop = aggregate.shop;
    final int daysAgo = aggregate.daysSinceAnchor();

    return TastePressScale(
      pressedScale: 0.985,
      child: TasteCard(
        onTap: onTap,
        padding: const EdgeInsets.all(TasteTrailSpacing.md),
      child: Column(
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              TasteShopThumbnail(
                uri: aggregate.coverPhotoUri,
                fallbackName: shop.name,
                category: shop.category,
                size: 72,
                borderRadius: TasteTrailSpacing.radiusMd,
              ),
              const SizedBox(width: TasteTrailSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            shop.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TasteTrailTypography.serif(
                              color: c.textPrimary,
                              fontSize: 17,
                            ),
                          ),
                        ),
                        const SizedBox(width: TasteTrailSpacing.sm),
                        StatusStamp(status: shop.status, compact: true),
                      ],
                    ),
                    const SizedBox(height: TasteTrailSpacing.xs),
                    Text(
                      <String>[
                        if (shop.area.isNotEmpty) shop.area,
                        if (shop.category.isNotEmpty) shop.category,
                        if (shop.price != null) '¥${shop.price}',
                        if (shop.visits > 0) '${shop.visits}次',
                        if (distanceLabel != null &&
                            distanceLabel!.trim().isNotEmpty)
                          distanceLabel!.trim(),
                      ].join(' · '),
                      style: TasteTrailTypography.mono(
                        color: c.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                    if (shop.note.isNotEmpty) ...<Widget>[
                      const SizedBox(height: TasteTrailSpacing.xs),
                      Text(
                        '“${shop.note}”',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          color: c.textSecondary,
                          height: 1.35,
                        ),
                      ),
                    ],
                    if (shop.tags.isNotEmpty) ...<Widget>[
                      const SizedBox(height: TasteTrailSpacing.xs),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: <Widget>[
                          ...shop.tags.take(3).map(
                            (String tag) => TasteChip(
                              label: tag,
                              tone: TasteChipTone.softTint,
                              fontSize: 10,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 3,
                              ),
                            ),
                          ),
                          if (shop.tags.length > 3)
                            TasteChip(
                              label: '+${shop.tags.length - 3}',
                              tone: TasteChipTone.tinted,
                              fontSize: 10,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 3,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          if (shop.status != ShopStatus.avoided) ...<Widget>[
            const SizedBox(height: TasteTrailSpacing.sm),
            DecayBar(status: shop.status, days: daysAgo),
          ],
          const SizedBox(height: TasteTrailSpacing.sm),
          Divider(height: 1, color: c.borderSubtle),
          const SizedBox(height: TasteTrailSpacing.sm),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Expanded(
                child: Text(
                  '${shop.status == ShopStatus.wishlist ? '预想菜：' : '必点：'}${shop.mustOrder.isEmpty ? '暂未填写' : shop.mustOrder.take(2).join(' / ')}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: c.brandTextOnTint,
                  ),
                ),
              ),
              const SizedBox(width: TasteTrailSpacing.sm),
              if (footerTrailing != null)
                footerTrailing!
              else
                Text(
                  shop.avoid.isNotEmpty
                      ? '避雷：${shop.avoid.first.split('（').first}'
                      : shop.updatedBy.split(' · ').first,
                  style: TextStyle(fontSize: 12, color: c.textMuted),
                ),
            ],
          ),
        ],
      ),
      ),
    );
  }
}
