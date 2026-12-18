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
      ShopStatus.triedOnce => (
          c.bgElevated,
          c.textSecondary,
          c.borderSubtle,
          false,
        ),
      ShopStatus.avoided => (
          c.bgCanvas,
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

    const double stampRadius = 5;
    final Widget inner = Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 3 : 4,
      ),
      decoration: dashed
          ? null
          : BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(stampRadius),
              border: Border.all(color: border, width: 1),
            ),
      child: Text(
        compact ? status.compactLabel : status.label,
        style: TextStyle(
          color: fg,
          fontSize: 12,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.3,
          height: 1.2,
        ),
      ),
    );

    final Widget stamp = dashed
        ? CustomPaint(
            painter: _DashedRoundedRectPainter(
              color: border,
              radius: stampRadius,
            ),
            child: inner,
          )
        : inner;

    return AnimatedSwitcher(
      duration: TasteTrailMotion.resolve(context, TasteTrailMotion.normal),
      switchInCurve: TasteTrailMotion.easeOut,
      switchOutCurve: TasteTrailMotion.easeOut,
      transitionBuilder: (Widget child, Animation<double> animation) {
        return FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.92, end: 1.0).animate(animation),
            child: child,
          ),
        );
      },
      child: KeyedSubtree(
        key: ValueKey<(ShopStatus, bool)>((status, compact)),
        child: stamp,
      ),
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
