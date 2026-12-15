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
  return showDialog<T>(
    context: context,
    builder: (BuildContext dialogCtx) {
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
