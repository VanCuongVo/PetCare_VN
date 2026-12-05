import 'package:material_ui/material_ui.dart';

/// Typography scale for PetCare VN with full Vietnamese diacritic clarity.
abstract final class PetCareTypography {
  static const String displayFont = 'Be Vietnam Pro';
  static const String bodyFont = 'Plus Jakarta Sans';
  static const String monoFont = 'JetBrains Mono';

  static const List<String> _vnFallback = [
    'Segoe UI',
    'Roboto',
    'SF Pro Text',
    'sans-serif',
  ];

  static const List<String> _monoFallback = [
    'Cascadia Mono',
    'Consolas',
    'Roboto Mono',
    'monospace',
  ];

  static const TextStyle displayMd = TextStyle(
    fontFamily: displayFont,
    fontFamilyFallback: _vnFallback,
    fontSize: 36,
    fontWeight: FontWeight.w700,
    height: 44 / 36,
    letterSpacing: -0.5,
  );

  static const TextStyle displayMdMobile = TextStyle(
    fontFamily: displayFont,
    fontFamilyFallback: _vnFallback,
    fontSize: 28,
    fontWeight: FontWeight.w700,
    height: 36 / 28,
    letterSpacing: -0.25,
  );

  static const TextStyle headlineLg = TextStyle(
    fontFamily: displayFont,
    fontFamilyFallback: _vnFallback,
    fontSize: 24,
    fontWeight: FontWeight.w700,
    height: 32 / 24,
    letterSpacing: -0.2,
  );

  static const TextStyle headlineMd = TextStyle(
    fontFamily: displayFont,
    fontFamilyFallback: _vnFallback,
    fontSize: 20,
    fontWeight: FontWeight.w600,
    height: 28 / 20,
    letterSpacing: -0.1,
  );

  static const TextStyle titleMd = TextStyle(
    fontFamily: displayFont,
    fontFamilyFallback: _vnFallback,
    fontSize: 16,
    fontWeight: FontWeight.w600,
    height: 24 / 16,
    letterSpacing: 0,
  );

  static const TextStyle bodyMd = TextStyle(
    fontFamily: bodyFont,
    fontFamilyFallback: _vnFallback,
    fontSize: 15,
    fontWeight: FontWeight.w400,
    height: 22 / 15,
    letterSpacing: 0,
  );

  static const TextStyle bodySm = TextStyle(
    fontFamily: bodyFont,
    fontFamilyFallback: _vnFallback,
    fontSize: 13,
    fontWeight: FontWeight.w400,
    height: 18 / 13,
    letterSpacing: 0,
  );

  static const TextStyle labelLg = TextStyle(
    fontFamily: bodyFont,
    fontFamilyFallback: _vnFallback,
    fontSize: 14,
    fontWeight: FontWeight.w600,
    height: 20 / 14,
    letterSpacing: 0.1,
  );

  static const TextStyle labelSm = TextStyle(
    fontFamily: bodyFont,
    fontFamilyFallback: _vnFallback,
    fontSize: 12,
    fontWeight: FontWeight.w600,
    height: 16 / 12,
    letterSpacing: 0.2,
  );

  static const TextStyle monoSm = TextStyle(
    fontFamily: monoFont,
    fontFamilyFallback: _monoFallback,
    fontSize: 12,
    fontWeight: FontWeight.w500,
    height: 16 / 12,
    letterSpacing: 0,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  static TextTheme buildTextTheme(Color primaryColor, Color secondaryColor) {
    return TextTheme(
      displayMedium: displayMd.copyWith(color: primaryColor),
      displaySmall: displayMdMobile.copyWith(color: primaryColor),
      headlineLarge: headlineLg.copyWith(color: primaryColor),
      headlineMedium: headlineMd.copyWith(color: primaryColor),
      titleMedium: titleMd.copyWith(color: primaryColor),
      titleSmall: labelLg.copyWith(color: primaryColor),
      bodyLarge: bodyMd.copyWith(color: primaryColor),
      bodyMedium: bodyMd.copyWith(color: primaryColor),
      bodySmall: bodySm.copyWith(color: secondaryColor),
      labelLarge: labelLg.copyWith(color: primaryColor),
      labelMedium: labelSm.copyWith(color: secondaryColor),
      labelSmall: labelSm.copyWith(color: secondaryColor),
    );
  }
}
