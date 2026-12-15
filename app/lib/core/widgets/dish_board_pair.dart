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
    this.onAddAvoid,
    this.inlineAvoidAddChild,
  });

  final List<String> mustOrder;
  final List<String> avoid;
  final int? maxItems;
  final VoidCallback? onAddMustOrder;
  final Widget? inlineAddChild;
  final VoidCallback? onAddAvoid;
  final Widget? inlineAvoidAddChild;

  @override
  Widget build(BuildContext context) {
    final TasteTrailColors c = context.ttColors;
    final Duration duration = TasteTrailMotion.resolve(
      context,
      TasteTrailMotion.fast,
    );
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
              padding: const EdgeInsets.all(TasteTrailSpacing.md),
              decoration: BoxDecoration(
                color: c.brandTint,
                borderRadius: BorderRadius.circular(TasteTrailSpacing.radiusMd),
                border: Border.all(
                  color: c.brandPrimary.withValues(alpha: 0.2),
                  width: 1,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: <Widget>[
                      Text(
                        '红榜必点',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: c.brandTextOnTint,
                        ),
                      ),
                      if (onAddMustOrder != null)
                        GestureDetector(
                          onTap: onAddMustOrder,
                          behavior: HitTestBehavior.opaque,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              minWidth: 44,
                              minHeight: 32,
                            ),
                            child: Align(
                              alignment: Alignment.centerRight,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                  vertical: 4,
                                ),
                                child: Text(
                                  '+ 补菜',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: c.brandTextOnTint,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  if (visibleMust.isEmpty)
                    Text(
                      '暂未填写',
                      style: TextStyle(fontSize: 13, color: c.textMuted),
                    )
                  else
                    ...visibleMust.map(
                      (String dish) => Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text(
                          dish,
                          style: TextStyle(
                            fontSize: 13,
                            color: c.textPrimary,
                            fontWeight: FontWeight.w500,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ),
                  AnimatedSwitcher(
                    duration: duration,
                    switchInCurve: TasteTrailMotion.easeOut,
                    switchOutCurve: TasteTrailMotion.easeOut,
                    transitionBuilder:
                        (Widget child, Animation<double> animation) {
                      return FadeTransition(
                        opacity: animation,
                        child: SizeTransition(
                          sizeFactor: animation,
                          alignment: Alignment.topCenter,
                          child: child,
                        ),
                      );
                    },
                    child: inlineAddChild == null
                        ? const SizedBox.shrink(
                            key: ValueKey<String>('must_empty'),
                          )
                        : Padding(
                            key: const ValueKey<String>('must_inline'),
                            padding: const EdgeInsets.only(
                              top: TasteTrailSpacing.sm,
                            ),
                            child: inlineAddChild!,
                          ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: TasteTrailSpacing.sm),
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(TasteTrailSpacing.md),
              decoration: BoxDecoration(
                color: c.bgElevated,
                borderRadius: BorderRadius.circular(TasteTrailSpacing.radiusMd),
                border: Border.all(color: c.borderSubtle, width: 1),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: <Widget>[
                      Text(
                        '黑榜避雷',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: c.textMuted,
                        ),
                      ),
                      if (onAddAvoid != null)
                        GestureDetector(
                          onTap: onAddAvoid,
                          behavior: HitTestBehavior.opaque,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              minWidth: 44,
                              minHeight: 32,
                            ),
                            child: Align(
                              alignment: Alignment.centerRight,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                  vertical: 4,
                                ),
                                child: Text(
                                  '+ 补菜',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: c.textSecondary,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  if (visibleAvoid.isEmpty)
                    Text(
                      '暂无避雷菜',
                      style: TextStyle(fontSize: 13, color: c.textMuted),
                    )
                  else
                    ...visibleAvoid.map(
                      (String dish) => Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text(
                          dish,
                          style: TextStyle(
                            fontSize: 13,
                            color: c.textSecondary,
                            decoration: TextDecoration.lineThrough,
                            decorationColor: c.textMuted,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ),
                  AnimatedSwitcher(
                    duration: duration,
                    switchInCurve: TasteTrailMotion.easeOut,
                    switchOutCurve: TasteTrailMotion.easeOut,
                    transitionBuilder:
                        (Widget child, Animation<double> animation) {
                      return FadeTransition(
                        opacity: animation,
                        child: SizeTransition(
                          sizeFactor: animation,
                          alignment: Alignment.topCenter,
                          child: child,
                        ),
                      );
                    },
                    child: inlineAvoidAddChild == null
                        ? const SizedBox.shrink(
                            key: ValueKey<String>('avoid_empty'),
                          )
                        : Padding(
                            key: const ValueKey<String>('avoid_inline'),
                            padding: const EdgeInsets.only(top: 6),
                            child: inlineAvoidAddChild!,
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
