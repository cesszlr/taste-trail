import 'package:material_ui/material_ui.dart';

import '../theme/taste_trail_theme.dart';

class TasteTextField extends StatelessWidget {
  const TasteTextField({
    super.key,
    required this.controller,
    this.focusNode,
    this.label,
    this.labelColor,
    this.hintText,
    this.fillColor,
    this.keyboardType,
    this.maxLength,
    this.style,
    this.onChanged,
    this.onSubmitted,
    this.suffixIcon,
    this.obscureText = false,
    this.autocorrect = true,
    this.contentPadding = const EdgeInsets.symmetric(
      horizontal: 11,
      vertical: 9,
    ),
  });

  final TextEditingController controller;
  final FocusNode? focusNode;
  final String? label;
  final Color? labelColor;
  final String? hintText;
  final Color? fillColor;
  final TextInputType? keyboardType;
  final int? maxLength;
  final TextStyle? style;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final Widget? suffixIcon;
  final bool obscureText;
  final bool autocorrect;
  final EdgeInsetsGeometry contentPadding;

  @override
  Widget build(BuildContext context) {
    final TasteTrailColors c = context.ttColors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (label != null) ...<Widget>[
          Text(
            label!,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: labelColor ?? c.textMuted,
            ),
          ),
          const SizedBox(height: 5),
        ],
        TextField(
          controller: controller,
          focusNode: focusNode,
          keyboardType: keyboardType,
          maxLength: maxLength,
          obscureText: obscureText,
          autocorrect: autocorrect,
          onChanged: onChanged,
          onSubmitted: onSubmitted,
          style:
              style ??
              TextStyle(
                fontSize: 13,
                color: c.textPrimary,
                fontWeight: FontWeight.w500,
              ),
          decoration: InputDecoration(
            hintText: hintText,
            hintStyle: TextStyle(fontSize: 12, color: c.textMuted),
            counterText: '',
            isDense: true,
            filled: true,
            fillColor: fillColor ?? c.bgElevated,
            contentPadding: contentPadding,
            suffixIcon: suffixIcon,
            suffixIconConstraints: suffixIcon != null
                ? const BoxConstraints(minWidth: 36, minHeight: 36)
                : null,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(9),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(9),
              borderSide: BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(9),
              borderSide: BorderSide(
                color: c.brandPrimary.withValues(alpha: 0.6),
                width: 1,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
