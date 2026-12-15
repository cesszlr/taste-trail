import 'package:material_ui/material_ui.dart';

import '../theme/taste_trail_theme.dart';
import 'taste_button.dart';

/// Unified brand-styled modal dialog replacing raw Material `AlertDialog`.
Future<T?> showTasteDialog<T>({
  required BuildContext context,
  required String title,
  required Widget Function(BuildContext dialogContext) contentBuilder,
  required List<Widget> Function(BuildContext dialogContext) actionsBuilder,
}) {
  final TasteTrailColors outerColors = context.ttColors;
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: outerColors.scrim,
    transitionDuration: TasteTrailMotion.resolve(
      context,
      TasteTrailMotion.fast,
    ),
    pageBuilder: (
      BuildContext dialogCtx,
      Animation<double> animation,
      Animation<double> secondaryAnimation,
    ) {
      final TasteTrailColors c = dialogCtx.ttColors;
      return Dialog(
        backgroundColor: c.bgSurface,
        surfaceTintColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(TasteTrailSpacing.radiusLg),
          side: BorderSide(color: c.borderSubtle, width: 1),
        ),
        child: Padding(
          padding: const EdgeInsets.all(TasteTrailSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                title,
                style: TasteTrailTypography.serif(
                  color: c.textPrimary,
                  fontSize: 18,
                ),
              ),
              const SizedBox(height: TasteTrailSpacing.md),
              contentBuilder(dialogCtx),
              const SizedBox(height: TasteTrailSpacing.xl),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: actionsBuilder(dialogCtx),
              ),
            ],
          ),
        ),
      );
    },
    transitionBuilder: (
      BuildContext ctx,
      Animation<double> animation,
      Animation<double> secondaryAnimation,
      Widget child,
    ) {
      final CurvedAnimation curved = CurvedAnimation(
        parent: animation,
        curve: TasteTrailMotion.easeOut,
      );
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.95, end: 1.0).animate(curved),
          child: child,
        ),
      );
    },
  );
}

/// Secondary cancel button designed to sit beside primary `TasteButton` inside `showTasteDialog`.
class TasteDialogCancelButton extends StatelessWidget {
  const TasteDialogCancelButton({
    super.key,
    this.label = '取消',
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return TasteButton(
      label: label,
      variant: TasteButtonVariant.subtle,
      height: 40,
      borderRadius: TasteTrailSpacing.radiusSm,
      fontSize: 13,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      onTap: onTap,
    );
  }
}
