import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../theme/taste_trail_theme.dart';

class TasteShopThumbnail extends StatelessWidget {
  const TasteShopThumbnail({
    super.key,
    this.uri,
    required this.fallbackName,
    this.category = '',
    this.size = 72,
    this.borderRadius = 11,
  });

  final String? uri;
  final String fallbackName;
  final String category;
  final double size;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final TasteTrailColors c = context.ttColors;
    final String? path = uri?.trim();

    Widget child;
    if (path != null && path.startsWith('assets/')) {
      child = Image.asset(
        path,
        width: size,
        height: size,
        fit: BoxFit.cover,
      );
    } else if (path != null && path.isNotEmpty && File(path).existsSync()) {
      child = Image.file(
        File(path),
        width: size,
        height: size,
        fit: BoxFit.cover,
      );
    } else {
      final String glyphSource =
          category.isNotEmpty ? category : (fallbackName.isNotEmpty ? fallbackName : '味');
      child = Container(
        width: size,
        height: size,
        color: c.bgElevated,
        alignment: Alignment.center,
        child: Text(
          glyphSource.substring(0, 1),
          style: TasteTrailTypography.serif(
            color: c.brandSecondary,
            fontSize: size * 0.32,
          ),
        ),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: child,
    );
  }
}
