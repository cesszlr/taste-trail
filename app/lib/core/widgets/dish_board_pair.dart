import 'package:material_ui/material_ui.dart';

import '../theme/taste_trail_theme.dart';

/// Side-by-side Red (Must-Order) vs Black (Avoid) dish board shared by Decide & Detail screens.
class DishBoardPair extends StatelessWidget {
  const DishBoardPair({
    super.key,
    required this.mustOrder,
    required this.avoid,
    this.maxItems,
    this.onAddMustOrder,
    this.inlineAddChild,
  });

  final List<String> mustOrder;
  final List<String> avoid;
  final int? maxItems;
  final VoidCallback? onAddMustOrder;
  final Widget? inlineAddChild;

  @override
  Widget build(BuildContext context) {
    final TasteTrailColors c = context.ttColors;
    final Iterable<String> visibleMust =
        maxItems != null ? mustOrder.take(maxItems!) : mustOrder;
    final Iterable<String> visibleAvoid =
        maxItems != null ? avoid.take(maxItems!) : avoid;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: c.brandTint,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Text(
                        '红榜必点',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: c.brandPrimary,
                        ),
                      ),
                      if (onAddMustOrder != null)
                        GestureDetector(
                          onTap: onAddMustOrder,
                          behavior: HitTestBehavior.opaque,
                          child: Text(
                            '+ 补菜',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: c.brandPrimary,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  if (visibleMust.isEmpty)
                    Text(
                      '暂未填写',
                      style: TextStyle(fontSize: 12, color: c.textMuted),
                    )
                  else
                    ...visibleMust.map(
                      (String dish) => Padding(
                        padding: const EdgeInsets.only(bottom: 3),
                        child: Text(
                          dish,
                          style: TextStyle(
                            fontSize: 12,
                            color: c.textPrimary,
                            fontWeight: FontWeight.w500,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ),
                  if (inlineAddChild != null) ...<Widget>[
                    const SizedBox(height: 6),
                    inlineAddChild!,
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: c.bgElevated,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    '黑榜避雷',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: c.textMuted,
                    ),
                  ),
                  const SizedBox(height: 5),
                  if (visibleAvoid.isEmpty)
                    Text(
                      '暂无避雷菜',
                      style: TextStyle(fontSize: 12, color: c.textMuted),
                    )
                  else
                    ...visibleAvoid.map(
                      (String dish) => Padding(
                        padding: const EdgeInsets.only(bottom: 3),
                        child: Text(
                          dish,
                          style: TextStyle(
                            fontSize: 12,
                            color: c.textSecondary,
                            decoration: TextDecoration.lineThrough,
                            decorationColor: c.textMuted,
                            height: 1.35,
                          ),
                        ),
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
