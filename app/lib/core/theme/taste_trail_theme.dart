import 'package:material_ui/material_ui.dart';

/// Semantic brand and surface colors derived from `docs/02-方案设计/品牌视觉规范.md`.
@immutable
class TasteTrailColors extends ThemeExtension<TasteTrailColors> {
  const TasteTrailColors({
    required this.isDark,
    required this.bgCanvas,
    required this.bgSurface,
    required this.bgElevated,
    required this.borderSubtle,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.brandPrimary,
    required this.brandCta,
    required this.brandSecondary,
    required this.brandTint,
    required this.brandTextOnTint,
    required this.scrim,
  });

  final bool isDark;
  final Color bgCanvas;
  final Color bgSurface;
  final Color bgElevated;
  final Color borderSubtle;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color brandPrimary;
  final Color brandCta;
  final Color brandSecondary;
  final Color brandTint;
  final Color brandTextOnTint;
  final Color scrim;

  static const TasteTrailColors light = TasteTrailColors(
    isDark: false,
    bgCanvas: Color(0xFFFAF5EE),
    bgSurface: Color(0xFFFFFFFF),
    bgElevated: Color(0xFFF2EAE0),
    borderSubtle: Color(0xFFE8DDD0),
    textPrimary: Color(0xFF3D2314),
    textSecondary: Color(0xFF7A5C48),
    textMuted: Color(0xFF856F5E),
    brandPrimary: Color(0xFFD96B27),
    brandCta: Color(0xFFD96B27),
    brandSecondary: Color(0xFF7A4424),
    brandTint: Color(0xFFFBECE1),
    brandTextOnTint: Color(0xFFB85318),
    scrim: Color(0x663D2314),
  );

  static const TasteTrailColors dark = TasteTrailColors(
    isDark: true,
    bgCanvas: Color(0xFF161618),
    bgSurface: Color(0xFF222226),
    bgElevated: Color(0xFF2B2B30),
    borderSubtle: Color(0xFF2E2E33),
    textPrimary: Color(0xFFF2EAE1),
    textSecondary: Color(0xFFA39A91),
    textMuted: Color(0xFF948D85),
    brandPrimary: Color(0xFFE5B869),
    brandCta: Color(0xFFD95D24),
    brandSecondary: Color(0xFFC69749),
    brandTint: Color(0xFF2E251B),
    brandTextOnTint: Color(0xFFE5B869),
    scrim: Color(0x99000000),
  );

  String get iconAsset => isDark
      ? 'assets/branding/icon-dark.jpeg'
      : 'assets/branding/icon-light.jpeg';

  String get logoWideAsset => isDark
      ? 'assets/branding/logo-wight-dark.jpeg'
      : 'assets/branding/logo-wight-light.jpeg';

  String get logoSquareAsset => isDark
      ? 'assets/branding/logo-dark.jpeg'
      : 'assets/branding/logo-light.jpeg';

  String get logoVerticalAsset => isDark
      ? 'assets/branding/logo-height-dark.jpeg'
      : 'assets/branding/logo-height-light.jpeg';

  @override
  TasteTrailColors copyWith({
    bool? isDark,
    Color? bgCanvas,
    Color? bgSurface,
    Color? bgElevated,
    Color? borderSubtle,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? brandPrimary,
    Color? brandCta,
    Color? brandSecondary,
    Color? brandTint,
    Color? brandTextOnTint,
    Color? scrim,
  }) {
    return TasteTrailColors(
      isDark: isDark ?? this.isDark,
      bgCanvas: bgCanvas ?? this.bgCanvas,
      bgSurface: bgSurface ?? this.bgSurface,
      bgElevated: bgElevated ?? this.bgElevated,
      borderSubtle: borderSubtle ?? this.borderSubtle,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      brandPrimary: brandPrimary ?? this.brandPrimary,
      brandCta: brandCta ?? this.brandCta,
      brandSecondary: brandSecondary ?? this.brandSecondary,
      brandTint: brandTint ?? this.brandTint,
      brandTextOnTint: brandTextOnTint ?? this.brandTextOnTint,
      scrim: scrim ?? this.scrim,
    );
  }

  @override
  TasteTrailColors lerp(covariant TasteTrailColors? other, double t) {
    if (other is! TasteTrailColors) return this;
    return TasteTrailColors(
      isDark: t < 0.5 ? isDark : other.isDark,
      bgCanvas: Color.lerp(bgCanvas, other.bgCanvas, t)!,
      bgSurface: Color.lerp(bgSurface, other.bgSurface, t)!,
      bgElevated: Color.lerp(bgElevated, other.bgElevated, t)!,
      borderSubtle: Color.lerp(borderSubtle, other.borderSubtle, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      brandPrimary: Color.lerp(brandPrimary, other.brandPrimary, t)!,
      brandCta: Color.lerp(brandCta, other.brandCta, t)!,
      brandSecondary: Color.lerp(brandSecondary, other.brandSecondary, t)!,
      brandTint: Color.lerp(brandTint, other.brandTint, t)!,
      brandTextOnTint: Color.lerp(brandTextOnTint, other.brandTextOnTint, t)!,
      scrim: Color.lerp(scrim, other.scrim, t)!,
    );
  }
}

extension TasteTrailThemeContext on BuildContext {
  TasteTrailColors get ttColors =>
      Theme.of(this).extension<TasteTrailColors>() ?? TasteTrailColors.light;
}

/// Strict 4pt/8pt spatial & corner-radius scale for TasteTrail UI.
class TasteTrailSpacing {
  TasteTrailSpacing._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;

  static const double radiusSm = 8;
  static const double radiusMd = 12;
  static const double radiusLg = 16;
  static const double radiusSheet = 24;
}

/// Restrained motion tokens for TasteTrail's calm, tactile feel.
class TasteTrailMotion {
  TasteTrailMotion._();

  static const Duration press = Duration(milliseconds: 100);
  static const Duration fast = Duration(milliseconds: 160);
  static const Duration normal = Duration(milliseconds: 220);
  static const Duration smooth = Duration(milliseconds: 260);

  static const Curve easeOut = Curves.easeOutCubic;
  static const Curve easeInOut = Curves.easeInOutCubic;

  /// Returns `Duration.zero` when the platform enables Reduce Motion.
  static Duration resolve(BuildContext context, Duration duration) {
    return MediaQuery.disableAnimationsOf(context) ? Duration.zero : duration;
  }
}

class TasteTrailTypography {
  TasteTrailTypography._();

  static const List<String> sansFallback = <String>[
    'PingFang SC',
    'Noto Sans SC',
    'Noto Sans CJK SC',
    'Hiragino Sans GB',
  ];

  static const List<String> serifFallback = <String>[
    'Songti SC',
    'STSong',
    'Noto Serif CJK SC',
    'Georgia',
  ];

  static const List<String> monoFallback = <String>[
    'SF Mono',
    'Menlo',
    ...sansFallback,
    'NotoSerifSC',
    'monospace',
  ];

  static TextStyle serif({
    required Color color,
    double fontSize = 16,
    FontWeight fontWeight = FontWeight.w700,
    double? height,
  }) {
    return TextStyle(
      fontFamily: 'NotoSerifSC',
      fontFamilyFallback: serifFallback,
      fontVariations: <FontVariation>[
        FontVariation('wght', fontWeight.value.toDouble()),
      ],
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      height: height,
    );
  }

  static TextStyle mono({
    required Color color,
    double fontSize = 12,
    FontWeight fontWeight = FontWeight.w500,
    double? height,
  }) {
    return TextStyle(
      fontFamily: 'JetBrainsMono',
      fontFamilyFallback: monoFallback,
      fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      height: height,
    );
  }
}

class TasteTrailTheme {
  TasteTrailTheme._();

  static ThemeData light() => _build(TasteTrailColors.light, Brightness.light);

  static ThemeData dark() => _build(TasteTrailColors.dark, Brightness.dark);

  static ThemeData _build(TasteTrailColors c, Brightness brightness) {
    final ColorScheme colorScheme = ColorScheme(
      brightness: brightness,
      primary: c.brandPrimary,
      onPrimary: c.isDark ? c.bgCanvas : Colors.white,
      secondary: c.brandSecondary,
      onSecondary: Colors.white,
      error: const Color(0xFFC44D34),
      onError: Colors.white,
      surface: c.bgSurface,
      onSurface: c.textPrimary,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: c.bgCanvas,
      dividerColor: c.borderSubtle,
      cardColor: c.bgSurface,
      textTheme: ThemeData(brightness: brightness).textTheme.apply(
            fontFamilyFallback: TasteTrailTypography.sansFallback,
          ),
      appBarTheme: AppBarTheme(
        backgroundColor: c.bgCanvas,
        foregroundColor: c.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.bgSurface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
        ),
      ),
      extensions: <ThemeExtension<dynamic>>[c],
    );
  }
}
