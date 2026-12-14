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
            style: TextStyle(fontSize: 11, color: c.textMuted),
          ),
          Text(
            days == 0 ? '今天种草' : '$days天前种草',
            style: TasteTrailTypography.mono(color: c.textMuted, fontSize: 11),
          ),
        ],
      );
    }

    final double progress = (days / 70.0).clamp(0.0, 1.0);
    final Color activeColor =
        status == ShopStatus.mustRevisit ? c.brandPrimary : c.brandSecondary;

    return Row(
      children: <Widget>[
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 4,
              backgroundColor: c.bgElevated,
              valueColor: AlwaysStoppedAnimation<Color>(activeColor),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          days == 0 ? '今天刚去' : '${days}d未去',
          style: TasteTrailTypography.mono(color: activeColor, fontSize: 11),
        ),
      ],
    );
  }
}
