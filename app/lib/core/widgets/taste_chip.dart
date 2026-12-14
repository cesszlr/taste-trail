import 'package:material_ui/material_ui.dart';

import '../theme/taste_trail_theme.dart';

enum TasteChipTone {
  /// Selected state uses solid `brandPrimary` (e.g. collection bar).
  solidPrimary,

  /// Selected state uses `brandTint` + `brandPrimary` border/text (e.g. intent tags, category pills).
  tinted,

  /// Static badge chip (non-interactive or light highlight tag).
  softTint,
}

class TasteChip extends StatelessWidget {
  const TasteChip({
    super.key,
    required this.label,
    this.selected = false,
    this.tone = TasteChipTone.tinted,
    this.onTap,
    this.padding = const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
    this.fontSize = 12,
  });

  final String label;
  final bool selected;
  final TasteChipTone tone;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final TasteTrailColors c = context.ttColors;

    final (Color bg, Color fg, Color border, FontWeight weight) = switch (tone) {
      TasteChipTone.solidPrimary => selected
          ? (
              c.brandPrimary,
              c.isDark ? c.bgCanvas : Colors.white,
              Colors.transparent,
              FontWeight.w700,
            )
          : (
              c.bgElevated,
              c.textSecondary,
              Colors.transparent,
              FontWeight.w500,
            ),
      TasteChipTone.tinted => selected
          ? (
              c.brandTint,
              c.brandPrimary,
              c.brandPrimary,
              FontWeight.w600,
            )
          : (
              c.bgElevated,
              c.textSecondary,
              Colors.transparent,
              FontWeight.w500,
            ),
      TasteChipTone.softTint => (
          c.brandTint,
          c.brandPrimary,
          Colors.transparent,
          FontWeight.w600,
        ),
    };

    final Widget content = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: border == Colors.transparent
            ? null
            : Border.all(color: border, width: 1),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: weight,
          color: fg,
          height: 1.15,
        ),
      ),
    );

    if (onTap == null) return content;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: content,
    );
  }
}
