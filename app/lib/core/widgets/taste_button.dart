import 'package:material_ui/material_ui.dart';

import '../theme/taste_trail_theme.dart';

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

    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(borderRadius),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(borderRadius),
        child: Container(
          height: height,
          width: fullWidth ? double.infinity : null,
          padding: padding,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(borderRadius),
            border: border == null ? null : Border.all(color: border),
          ),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: FontWeight.w700,
              color: fg,
            ),
          ),
        ),
      ),
    );
  }
}
