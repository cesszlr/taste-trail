import 'package:material_ui/material_ui.dart';

import '../../features/library/domain/shop_aggregate.dart';
import '../database/app_database.dart';
import '../database/shop_status.dart';
import '../theme/taste_trail_theme.dart';
import 'decay_bar.dart';
import 'status_stamp.dart';
import 'taste_card.dart';
import 'taste_shop_thumbnail.dart';

/// High-density shop memory card matching `preview-light.png` & `preview-dark.png`.
class ShopSummaryCard extends StatelessWidget {
  const ShopSummaryCard({
    super.key,
    required this.aggregate,
    required this.onTap,
  });

  final ShopAggregate aggregate;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final TasteTrailColors c = context.ttColors;
    final Shop shop = aggregate.shop;
    final int daysAgo = aggregate.daysSinceAnchor();

    return TasteCard(
      onTap: onTap,
      padding: const EdgeInsets.all(12),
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
                borderRadius: 11,
              ),
              const SizedBox(width: 11),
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
                              fontSize: 16,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        StatusStamp(status: shop.status, compact: true),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      <String>[
                        if (shop.area.isNotEmpty) shop.area,
                        if (shop.category.isNotEmpty) shop.category,
                        if (shop.price != null) '¥${shop.price}',
                        if (shop.visits > 0) '${shop.visits}次',
                      ].join(' · '),
                      style: TasteTrailTypography.mono(
                        color: c.textSecondary,
                        fontSize: 11,
                      ),
                    ),
                    if (shop.note.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 5),
                      Text(
                        '“${shop.note}”',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: c.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          if (shop.status != ShopStatus.avoided) ...<Widget>[
            const SizedBox(height: 9),
            DecayBar(status: shop.status, days: daysAgo),
          ],
          const SizedBox(height: 8),
          Divider(height: 1, color: c.borderSubtle),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Expanded(
                child: Text(
                  '${shop.status == ShopStatus.wishlist ? '预想菜：' : '必点：'}${shop.mustOrder.isEmpty ? '暂未填写' : shop.mustOrder.take(2).join(' / ')}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: c.brandPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                shop.avoid.isNotEmpty
                    ? '避雷：${shop.avoid.first.split('（').first}'
                    : shop.updatedBy.split(' · ').first,
                style: TextStyle(fontSize: 11, color: c.textMuted),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
