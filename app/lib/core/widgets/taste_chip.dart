import 'package:material_ui/material_ui.dart';

import '../theme/taste_trail_theme.dart';
import 'taste_press_scale.dart';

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
    this.onDelete,
    this.padding = const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    this.fontSize = 12,
    this.maxWidth,
  });

  final String label;
  final bool selected;
  final TasteChipTone tone;
  final VoidCallback? onTap;
  final VoidCallback? onDelete;
  final EdgeInsetsGeometry padding;
  final double fontSize;
  final double? maxWidth;

  @override
  Widget build(BuildContext context) {
    final TasteTrailColors c = context.ttColors;

    final (
      Color bg,
      Color fg,
      Color border,
      FontWeight weight,
    ) = switch (tone) {
      TasteChipTone.solidPrimary =>
        selected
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
      TasteChipTone.tinted =>
        selected
            ? (c.brandTint, c.brandTextOnTint, c.brandPrimary, FontWeight.w600)
            : (
                c.bgElevated,
                c.textSecondary,
                Colors.transparent,
                FontWeight.w500,
              ),
      TasteChipTone.softTint => (
        c.brandTint,
        c.brandTextOnTint,
        Colors.transparent,
        FontWeight.w600,
      ),
    };

    final Duration duration = TasteTrailMotion.resolve(
      context,
      TasteTrailMotion.fast,
    );
    final TextStyle labelStyle = TextStyle(
      fontSize: fontSize,
      fontWeight: weight,
      color: fg,
      height: 1.15,
    );

    final Widget labelWidget = maxWidth == null
        ? Text(label)
        : Text(
            label,
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.ellipsis,
          );

    final Widget content = AnimatedContainer(
      duration: duration,
      curve: TasteTrailMotion.easeOut,
      constraints: maxWidth == null ? null : BoxConstraints(maxWidth: maxWidth!),
      padding: padding,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: border, width: 1),
      ),
      child: AnimatedDefaultTextStyle(
        duration: duration,
        curve: TasteTrailMotion.easeOut,
        style: labelStyle,
        child: onDelete == null
            ? labelWidget
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  if (maxWidth == null)
                    labelWidget
                  else
                    Flexible(child: labelWidget),
                  const SizedBox(width: 4),
                  GestureDetector(
                    onTap: onDelete,
                    behavior: HitTestBehavior.opaque,
                    child: Semantics(
                      label: '删除$label',
                      button: true,
                      child: Padding(
                        padding: const EdgeInsets.all(6),
                        child: Icon(
                          Icons.close_rounded,
                          size: 14,
                          color: fg.withValues(alpha: 0.82),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );

    if (onTap == null) return content;
    return TastePressScale(
      pressedScale: 0.96,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: content,
      ),
    );
  }
}
