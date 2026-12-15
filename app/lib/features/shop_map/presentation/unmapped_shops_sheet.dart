import 'package:material_ui/material_ui.dart';

import '../../../core/theme/taste_trail_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../library/domain/shop_aggregate.dart';

/// Bottom sheet listing filtered shops that currently have no GCJ-02 coordinates.
Future<void> showUnmappedShopsSheet(
  BuildContext context, {
  required List<ShopAggregate> shops,
  required ValueChanged<String> onOpenShop,
}) async {
  final TasteTrailColors c = context.ttColors;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: c.bgCanvas,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (BuildContext sheetCtx) {
      return DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.56,
        minChildSize: 0.35,
        maxChildSize: 0.85,
        builder: (BuildContext ctx, ScrollController scrollController) {
          return Column(
            children: <Widget>[
              const SizedBox(height: TasteTrailSpacing.sm),
              Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: c.borderSubtle,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  TasteTrailSpacing.lg,
                  TasteTrailSpacing.md,
                  TasteTrailSpacing.lg,
                  TasteTrailSpacing.sm,
                ),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            '暂无坐标的店铺（${shops.length}）',
                            style: TasteTrailTypography.serif(
                              color: c.textPrimary,
                              fontSize: 18,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '点击进入店铺档案即可补充位置与地图坐标',
                            style: TextStyle(
                              fontSize: 12,
                              color: c.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(sheetCtx).pop(),
                      icon: Icon(Icons.close, color: c.textSecondary),
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: c.borderSubtle),
              Expanded(
                child: ListView.separated(
                  controller: scrollController,
                  padding: const EdgeInsets.all(TasteTrailSpacing.lg),
                  itemCount: shops.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: TasteTrailSpacing.md),
                  itemBuilder: (BuildContext ctx, int index) {
                    final ShopAggregate agg = shops[index];
                    return ShopSummaryCard(
                      aggregate: agg,
                      onTap: () {
                        Navigator.of(sheetCtx).pop();
                        onOpenShop(agg.shop.id);
                      },
                    );
                  },
                ),
              ),
            ],
          );
        },
      );
    },
  );
}
