import 'package:material_ui/material_ui.dart';

import 'petcare_colors.dart';
import 'petcare_tokens.dart';
import 'petcare_typography.dart';

abstract final class PetCareTheme {
  static ThemeData light() {
    const colorScheme = ColorScheme(
      brightness: Brightness.light,
      primary: PetCarePalette.lightPrimary,
      onPrimary: PetCarePalette.lightOnPrimary,
      primaryContainer: PetCarePalette.lightPrimaryContainer,
      onPrimaryContainer: PetCarePalette.lightOnPrimaryContainer,
      secondary: PetCarePalette.lightSecondary,
      onSecondary: PetCarePalette.lightOnSecondary,
      secondaryContainer: PetCarePalette.lightSecondaryContainer,
      onSecondaryContainer: PetCarePalette.lightOnSecondaryContainer,
      tertiary: PetCarePalette.calmingTeal,
      onTertiary: Colors.white,
      tertiaryContainer: PetCarePalette.tealTint,
      onTertiaryContainer: PetCarePalette.lightOnPrimaryContainer,
      error: PetCarePalette.lightError,
      onError: PetCarePalette.lightOnError,
      errorContainer: PetCarePalette.lightErrorContainer,
      onErrorContainer: PetCarePalette.lightOnErrorContainer,
      surface: PetCarePalette.lightSurface,
      onSurface: PetCarePalette.lightOnSurface,
      surfaceContainerLowest: PetCarePalette.lightSurface,
      surfaceContainerLow: PetCarePalette.lightSurfaceContainerLow,
      surfaceContainer: PetCarePalette.lightSurfaceContainer,
      surfaceContainerHigh: PetCarePalette.lightSurfaceContainerHigh,
      surfaceContainerHighest: PetCarePalette.lightSurfaceContainerHigh,
      onSurfaceVariant: PetCarePalette.lightOnSurfaceVariant,
      outline: PetCarePalette.lightOutline,
      outlineVariant: PetCarePalette.lightOutlineVariant,
      shadow: Color(0xFF0F172A),
      scrim: Color(0xFF0F172A),
      inverseSurface: Color(0xFF0F172A),
      onInverseSurface: Color(0xFFF8FAFC),
      inversePrimary: PetCarePalette.darkPrimary,
    );

    return _buildTheme(
      colorScheme: colorScheme,
      semantic: PetCareSemanticColors.light,
      scaffoldBg: PetCarePalette.lightBackground,
    );
  }

  static ThemeData dark() {
    const colorScheme = ColorScheme(
      brightness: Brightness.dark,
      primary: PetCarePalette.darkPrimary,
      onPrimary: PetCarePalette.darkOnPrimary,
      primaryContainer: PetCarePalette.darkPrimaryContainer,
      onPrimaryContainer: PetCarePalette.darkOnPrimaryContainer,
      secondary: PetCarePalette.darkSecondary,
      onSecondary: PetCarePalette.darkOnSecondary,
      secondaryContainer: PetCarePalette.darkSecondaryContainer,
      onSecondaryContainer: PetCarePalette.darkOnSecondaryContainer,
      tertiary: Color(0xFF2DD4BF),
      onTertiary: Color(0xFF003732),
      tertiaryContainer: Color(0xFF132C2B),
      onTertiaryContainer: Color(0xFFCCFBF1),
      error: PetCarePalette.darkError,
      onError: PetCarePalette.darkOnError,
      errorContainer: PetCarePalette.darkErrorContainer,
      onErrorContainer: PetCarePalette.darkOnErrorContainer,
      surface: PetCarePalette.darkSurface,
      onSurface: PetCarePalette.darkOnSurface,
      surfaceContainerLowest: PetCarePalette.darkBackground,
      surfaceContainerLow: PetCarePalette.darkSurfaceContainerLow,
      surfaceContainer: PetCarePalette.darkSurfaceContainer,
      surfaceContainerHigh: PetCarePalette.darkSurfaceContainerHigh,
      surfaceContainerHighest: PetCarePalette.darkSurfaceContainerHigh,
      onSurfaceVariant: PetCarePalette.darkOnSurfaceVariant,
      outline: PetCarePalette.darkOutline,
      outlineVariant: PetCarePalette.darkOutlineVariant,
      shadow: Colors.black,
      scrim: Colors.black,
      inverseSurface: Color(0xFFE0E3E5),
      onInverseSurface: Color(0xFF191C1E),
      inversePrimary: PetCarePalette.lightPrimary,
    );

    return _buildTheme(
      colorScheme: colorScheme,
      semantic: PetCareSemanticColors.dark,
      scaffoldBg: PetCarePalette.darkBackground,
    );
  }

  static ThemeData _buildTheme({
    required ColorScheme colorScheme,
    required PetCareSemanticColors semantic,
    required Color scaffoldBg,
  }) {
    final textTheme = PetCareTypography.buildTextTheme(
      colorScheme.onSurface,
      colorScheme.onSurfaceVariant,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: scaffoldBg,
      textTheme: textTheme,
      extensions: [semantic],
      appBarTheme: AppBarTheme(
        backgroundColor: scaffoldBg,
        foregroundColor: colorScheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: PetCareTypography.headlineMd.copyWith(
          color: colorScheme.onSurface,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colorScheme.surfaceContainer,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: PetCareSpacing.gutterLg,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: PetCareRadii.mdBorder,
          borderSide: BorderSide(color: colorScheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: PetCareRadii.mdBorder,
          borderSide: BorderSide(color: colorScheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: PetCareRadii.mdBorder,
          borderSide: BorderSide(color: semantic.calmingTeal, width: 1.5),
        ),
        labelStyle: PetCareTypography.bodySm.copyWith(
          color: colorScheme.onSurfaceVariant,
        ),
        hintStyle: PetCareTypography.bodyMd.copyWith(
          color: colorScheme.outline,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: colorScheme.inverseSurface,
        contentTextStyle: PetCareTypography.bodySm.copyWith(
          color: colorScheme.onInverseSurface,
        ),
        shape: RoundedRectangleBorder(borderRadius: PetCareRadii.mdBorder),
      ),
      dividerTheme: DividerThemeData(
        color: colorScheme.outlineVariant,
        thickness: 1,
        space: 1,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: colorScheme.surface,
        surfaceTintColor: Colors.transparent,
        modalBarrierColor: const Color(0x660F172A),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(PetCareRadii.xl),
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: colorScheme.surfaceContainer,
        selectedColor: colorScheme.primaryContainer,
        labelStyle: PetCareTypography.labelSm.copyWith(
          color: colorScheme.onSurface,
        ),
        side: BorderSide(color: colorScheme.outlineVariant),
        shape: RoundedRectangleBorder(borderRadius: PetCareRadii.fullBorder),
      ),
    );
  }
}
