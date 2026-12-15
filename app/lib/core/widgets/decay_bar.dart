import 'package:material_ui/material_ui.dart';

import '../../core/database/shop_status.dart';
import '../theme/taste_trail_theme.dart';

class DecayBar extends StatelessWidget {
  const DecayBar({
    super.key,
    required this.status,
    required this.days,
  });

  final ShopStatus status;
  final int days;

  @override
  Widget build(BuildContext context) {
    final TasteTrailColors c = context.ttColors;
    if (status == ShopStatus.avoided) {
      return const SizedBox.shrink();
    }

    if (status == ShopStatus.wishlist) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          Text(
            '想吃清单 · 未打卡',
            style: TextStyle(fontSize: 12, color: c.textMuted),
          ),
          Text(
            days == 0 ? '今天种草' : '$days天前种草',
            style: TasteTrailTypography.mono(color: c.textMuted, fontSize: 12),
          ),
        ],
      );
    }

    final Color activeColor =
        status == ShopStatus.mustRevisit ? c.brandPrimary : c.brandSecondary;
    final Color labelColor =
        status == ShopStatus.mustRevisit ? c.brandTextOnTint : c.brandSecondary;

    if (days == 0) {
      return Row(
        children: <Widget>[
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: activeColor,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            '今天刚去',
            style: TasteTrailTypography.mono(color: labelColor, fontSize: 12),
          ),
        ],
      );
    }

    final double progress = (days / 70.0).clamp(0.0, 1.0);
    final Duration duration = TasteTrailMotion.resolve(
      context,
      TasteTrailMotion.smooth,
    );

    return Row(
      children: <Widget>[
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0.0, end: progress),
              duration: duration,
              curve: TasteTrailMotion.easeOut,
              builder: (BuildContext context, double value, _) {
                return LinearProgressIndicator(
                  value: value,
                  minHeight: 4,
                  backgroundColor: c.bgElevated,
                  valueColor: AlwaysStoppedAnimation<Color>(activeColor),
                );
              },
            ),
          ),
        ),
        const SizedBox(width: TasteTrailSpacing.sm),
        Text(
          '${days}d未去',
          style: TasteTrailTypography.mono(
            color: labelColor,
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}
