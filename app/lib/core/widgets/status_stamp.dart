import 'package:material_ui/material_ui.dart';

import '../database/shop_status.dart';
import '../theme/taste_trail_theme.dart';

class StatusStamp extends StatelessWidget {
  const StatusStamp({
    super.key,
    required this.status,
    this.compact = false,
  });

  final ShopStatus status;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final TasteTrailColors c = context.ttColors;

    final (Color bg, Color fg, Color border, bool dashed) = switch (status) {
      ShopStatus.mustRevisit => (
          c.isDark ? c.brandTint : c.brandCta,
          c.isDark ? c.brandPrimary : Colors.white,
          c.isDark ? c.brandPrimary : c.brandCta,
          false,
        ),
      ShopStatus.wishlist => (
          Colors.transparent,
          c.brandPrimary,
          c.brandPrimary,
          true,
        ),
      ShopStatus.avoided => (
          c.bgElevated,
          c.textMuted,
          c.borderSubtle,
          false,
        ),
      ShopStatus.casual => (
          c.brandTint,
          c.brandSecondary,
          c.borderSubtle,
          false,
        ),
    };

    final Widget inner = Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 7 : 9,
        vertical: compact ? 2 : 3,
      ),
      decoration: dashed
          ? null
          : BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: border, width: 1),
            ),
      child: Text(
        compact ? status.compactLabel : status.label,
        style: TextStyle(
          color: fg,
          fontSize: compact ? 11 : 12,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.3,
          height: 1.2,
        ),
      ),
    );

    if (!dashed) return inner;
    return CustomPaint(
      painter: _DashedRoundedRectPainter(color: border, radius: 6),
      child: inner,
    );
  }
}

class _DashedRoundedRectPainter extends CustomPainter {
  _DashedRoundedRectPainter({required this.color, required this.radius});

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = color
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;

    final RRect rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    final Path path = Path()..addRRect(rrect);
    const double dash = 3.5;
    const double gap = 2.5;
    for (final metric in path.computeMetrics()) {
      double distance = 0;
      while (distance < metric.length) {
        final double next = (distance + dash).clamp(0, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRoundedRectPainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.radius != radius;
  }
}
