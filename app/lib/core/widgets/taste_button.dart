import 'package:material_ui/material_ui.dart';

import '../theme/taste_trail_theme.dart';
import 'taste_press_scale.dart';

enum TasteButtonVariant { primary, tinted, subtle }

class TasteButton extends StatelessWidget {
  const TasteButton({
    super.key,
    required this.label,
    required this.onTap,
    this.variant = TasteButtonVariant.primary,
    this.height = 40,
    this.borderRadius = 10,
    this.padding = const EdgeInsets.symmetric(horizontal: 14),
    this.fontSize = 13,
    this.fullWidth = false,
  });

  final String label;
  final VoidCallback? onTap;
  final TasteButtonVariant variant;
  final double height;
  final double borderRadius;
  final EdgeInsetsGeometry padding;
  final double fontSize;
  final bool fullWidth;

  @override
  Widget build(BuildContext context) {
    final TasteTrailColors c = context.ttColors;
    final bool disabled = onTap == null;

    final (Color bg, Color fg, Color? border) = switch (variant) {
      TasteButtonVariant.primary => (
          disabled ? c.textMuted : c.brandCta,
          Colors.white,
          null,
        ),
      TasteButtonVariant.tinted => (
          c.brandTint,
          c.brandPrimary,
          c.borderSubtle,
        ),
      TasteButtonVariant.subtle => (
          c.bgElevated,
          c.textPrimary,
          c.borderSubtle,
        ),
    };

    final Duration duration = TasteTrailMotion.resolve(
      context,
      TasteTrailMotion.fast,
    );

    return TastePressScale(
      enabled: !disabled,
      pressedScale: 0.97,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(borderRadius),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(borderRadius),
          child: AnimatedContainer(
            duration: duration,
            curve: TasteTrailMotion.easeOut,
            height: height,
            width: fullWidth ? double.infinity : null,
            padding: padding,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(borderRadius),
              border: border == null ? null : Border.all(color: border),
            ),
            child: AnimatedDefaultTextStyle(
              duration: duration,
              curve: TasteTrailMotion.easeOut,
              style: TextStyle(
                fontSize: fontSize,
                fontWeight: FontWeight.w700,
                color: fg,
              ),
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
