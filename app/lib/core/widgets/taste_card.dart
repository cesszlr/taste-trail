import 'package:material_ui/material_ui.dart';

import '../theme/taste_trail_theme.dart';

class TasteCard extends StatelessWidget {
  const TasteCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(TasteTrailSpacing.md),
    this.borderRadius = TasteTrailSpacing.radiusMd,
    this.highlighted = false,
    this.dashed = false,
    this.backgroundColor,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final bool highlighted;
  final bool dashed;
  final Color? backgroundColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final TasteTrailColors c = context.ttColors;
    final Color borderColor =
        highlighted || dashed ? c.brandPrimary : c.borderSubtle;

    final Widget body = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: backgroundColor ?? c.bgSurface,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(
          color: dashed ? borderColor.withValues(alpha: 0.75) : borderColor,
          width: highlighted ? 1.5 : 1,
        ),
        boxShadow: c.isDark
            ? const <BoxShadow>[]
            : <BoxShadow>[
                BoxShadow(
                  color: const Color(0xFF3D2314).withValues(alpha: 0.05),
                  blurRadius: 12,
                  offset: const Offset(0, 3),
                ),
              ],
      ),
      child: child,
    );

    if (onTap == null) return body;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(borderRadius),
        child: body,
      ),
    );
  }
}
