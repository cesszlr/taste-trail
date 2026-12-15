import 'package:material_ui/material_ui.dart';

import '../theme/taste_trail_theme.dart';
import 'taste_press_scale.dart';

class TasteTrailBottomNav extends StatelessWidget {
  const TasteTrailBottomNav({
    super.key,
    required this.currentIndex,
    required this.onSelectTab,
    required this.onOpenQuickLog,
  });

  final int currentIndex;
  final ValueChanged<int> onSelectTab;
  final VoidCallback onOpenQuickLog;

  @override
  Widget build(BuildContext context) {
    final TasteTrailColors c = context.ttColors;

    return Container(
      decoration: BoxDecoration(
        color: c.bgCanvas,
        border: Border(top: BorderSide(color: c.borderSubtle, width: 1)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: TasteTrailSpacing.md),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: _NavTabButton(
                    label: '食迹',
                    icon: Icons.menu_book_outlined,
                    activeIcon: Icons.menu_book_rounded,
                    active: currentIndex == 0,
                    onTap: () => onSelectTab(0),
                  ),
                ),
                Expanded(
                  child: _NavTabButton(
                    label: '吃什么',
                    icon: Icons.restaurant_outlined,
                    activeIcon: Icons.restaurant_rounded,
                    active: currentIndex == 1,
                    onTap: () => onSelectTab(1),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: TasteTrailSpacing.xs,
                  ),
                  child: TastePressScale(
                    pressedScale: 0.95,
                    child: GestureDetector(
                      onTap: onOpenQuickLog,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: c.brandCta,
                          borderRadius: BorderRadius.circular(999),
                          boxShadow: <BoxShadow>[
                            BoxShadow(
                              color: c.brandCta.withValues(alpha: 0.28),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: const Text(
                          '+ 记一家',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: _NavTabButton(
                    label: '我的',
                    icon: Icons.person_outline_rounded,
                    activeIcon: Icons.person_rounded,
                    active: currentIndex == 2,
                    onTap: () => onSelectTab(2),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavTabButton extends StatelessWidget {
  const _NavTabButton({
    required this.label,
    required this.icon,
    required this.activeIcon,
    required this.active,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final IconData activeIcon;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final TasteTrailColors c = context.ttColors;
    final Color color = active ? c.brandPrimary : c.textMuted;
    final Duration duration = TasteTrailMotion.resolve(
      context,
      TasteTrailMotion.fast,
    );
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        height: double.infinity,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            AnimatedScale(
              scale: active ? 1.06 : 1.0,
              duration: duration,
              curve: TasteTrailMotion.easeOut,
              child: Icon(
                active ? activeIcon : icon,
                size: 20,
                color: color,
              ),
            ),
            const SizedBox(height: 2),
            AnimatedDefaultTextStyle(
              duration: duration,
              curve: TasteTrailMotion.easeOut,
              style: TextStyle(
                fontSize: 12,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                color: color,
              ),
              child: Text(label),
            ),
          ],
        ),
      ),
    );
  }
}
