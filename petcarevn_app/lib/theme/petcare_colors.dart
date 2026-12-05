import 'package:material_ui/material_ui.dart';

/// Core brand & semantic palette for PetCare VN — Warm Medical Pet Passport.
abstract final class PetCarePalette {
  // Brand & Semantic Accents
  static const Color calmingTeal = Color(0xFF0D9488);
  static const Color warmAmber = Color(0xFFF59E0B);
  static const Color safeGreen = Color(0xFF10B981);
  static const Color warningAmber = Color(0xFFF59E0B);
  static const Color urgentRed = Color(0xFFEF4444);

  // Tinted Semantic Surfaces (Light)
  static const Color tealTint = Color(0xFFF0FDFA);
  static const Color safeSurface = Color(0xFFECFDF5);
  static const Color warningSurface = Color(0xFFFFFBEB);
  static const Color urgentSurface = Color(0xFFFEF2F2);

  // Light Scheme Tokens
  static const Color lightPrimary = Color(0xFF00685F);
  static const Color lightOnPrimary = Color(0xFFFFFFFF);
  static const Color lightPrimaryContainer = Color(0xFFCCFBF1);
  static const Color lightOnPrimaryContainer = Color(0xFF134E4A);
  static const Color lightSecondary = Color(0xFFB45309);
  static const Color lightOnSecondary = Color(0xFFFFFFFF);
  static const Color lightSecondaryContainer = Color(0xFFFEF3C7);
  static const Color lightOnSecondaryContainer = Color(0xFF78350F);
  static const Color lightBackground = Color(0xFFF8FAFC);
  static const Color lightOnBackground = Color(0xFF0F172A);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightOnSurface = Color(0xFF0F172A);
  static const Color lightSurfaceContainerLow = Color(0xFFF8FAFC);
  static const Color lightSurfaceContainer = Color(0xFFF1F5F9);
  static const Color lightSurfaceContainerHigh = Color(0xFFE2E8F0);
  static const Color lightOnSurfaceVariant = Color(0xFF475569);
  static const Color lightOutline = Color(0xFF64748B);
  static const Color lightOutlineVariant = Color(0xFFE2E8F0);
  static const Color lightError = Color(0xFFDC2626);
  static const Color lightOnError = Color(0xFFFFFFFF);
  static const Color lightErrorContainer = Color(0xFFFEE2E2);
  static const Color lightOnErrorContainer = Color(0xFF991B1B);

  // Dark Scheme Tokens
  static const Color darkPrimary = Color(0xFF6BD8CB);
  static const Color darkOnPrimary = Color(0xFF003732);
  static const Color darkPrimaryContainer = Color(0xFF29A195);
  static const Color darkOnPrimaryContainer = Color(0xFF00211D);
  static const Color darkSecondary = Color(0xFFFFB95F);
  static const Color darkOnSecondary = Color(0xFF472A00);
  static const Color darkSecondaryContainer = Color(0xFFEE9800);
  static const Color darkOnSecondaryContainer = Color(0xFF5B3800);
  static const Color darkBackground = Color(0xFF101415);
  static const Color darkOnBackground = Color(0xFFE0E3E5);
  static const Color darkSurface = Color(0xFF191C1E);
  static const Color darkOnSurface = Color(0xFFE0E3E5);
  static const Color darkSurfaceContainerLow = Color(0xFF191C1E);
  static const Color darkSurfaceContainer = Color(0xFF1D2022);
  static const Color darkSurfaceContainerHigh = Color(0xFF272A2C);
  static const Color darkOnSurfaceVariant = Color(0xFFBCC9C6);
  static const Color darkOutline = Color(0xFF879391);
  static const Color darkOutlineVariant = Color(0xFF3D4947);
  static const Color darkError = Color(0xFFFFB4AB);
  static const Color darkOnError = Color(0xFF690005);
  static const Color darkErrorContainer = Color(0xFF93000A);
  static const Color darkOnErrorContainer = Color(0xFFFFDAD6);
}

/// Semantic health status & warm brand colors exposed via [ThemeExtension].
@immutable
class PetCareSemanticColors extends ThemeExtension<PetCareSemanticColors> {
  const PetCareSemanticColors({
    required this.calmingTeal,
    required this.tealTint,
    required this.warmAmber,
    required this.safe,
    required this.safeSurface,
    required this.safeOnSurface,
    required this.warning,
    required this.warningSurface,
    required this.warningOnSurface,
    required this.urgent,
    required this.urgentSurface,
    required this.urgentOnSurface,
    required this.cardSurface,
    required this.canvasBackground,
  });

  final Color calmingTeal;
  final Color tealTint;
  final Color warmAmber;
  final Color safe;
  final Color safeSurface;
  final Color safeOnSurface;
  final Color warning;
  final Color warningSurface;
  final Color warningOnSurface;
  final Color urgent;
  final Color urgentSurface;
  final Color urgentOnSurface;
  final Color cardSurface;
  final Color canvasBackground;

  static const PetCareSemanticColors light = PetCareSemanticColors(
    calmingTeal: PetCarePalette.calmingTeal,
    tealTint: PetCarePalette.tealTint,
    warmAmber: PetCarePalette.warmAmber,
    safe: PetCarePalette.safeGreen,
    safeSurface: PetCarePalette.safeSurface,
    safeOnSurface: Color(0xFF065F46),
    warning: PetCarePalette.warningAmber,
    warningSurface: PetCarePalette.warningSurface,
    warningOnSurface: Color(0xFF92400E),
    urgent: PetCarePalette.urgentRed,
    urgentSurface: PetCarePalette.urgentSurface,
    urgentOnSurface: Color(0xFF991B1B),
    cardSurface: PetCarePalette.lightSurface,
    canvasBackground: PetCarePalette.lightBackground,
  );

  static const PetCareSemanticColors dark = PetCareSemanticColors(
    calmingTeal: Color(0xFF2DD4BF),
    tealTint: Color(0xFF132C2B),
    warmAmber: Color(0xFFFBBF24),
    safe: Color(0xFF34D399),
    safeSurface: Color(0xFF0E2A22),
    safeOnSurface: Color(0xFFA7F3D0),
    warning: Color(0xFFFBBF24),
    warningSurface: Color(0xFF2E2311),
    warningOnSurface: Color(0xFFFDE68A),
    urgent: Color(0xFFF87171),
    urgentSurface: Color(0xFF311719),
    urgentOnSurface: Color(0xFFFECACA),
    cardSurface: PetCarePalette.darkSurface,
    canvasBackground: PetCarePalette.darkBackground,
  );

  @override
  PetCareSemanticColors copyWith({
    Color? calmingTeal,
    Color? tealTint,
    Color? warmAmber,
    Color? safe,
    Color? safeSurface,
    Color? safeOnSurface,
    Color? warning,
    Color? warningSurface,
    Color? warningOnSurface,
    Color? urgent,
    Color? urgentSurface,
    Color? urgentOnSurface,
    Color? cardSurface,
    Color? canvasBackground,
  }) {
    return PetCareSemanticColors(
      calmingTeal: calmingTeal ?? this.calmingTeal,
      tealTint: tealTint ?? this.tealTint,
      warmAmber: warmAmber ?? this.warmAmber,
      safe: safe ?? this.safe,
      safeSurface: safeSurface ?? this.safeSurface,
      safeOnSurface: safeOnSurface ?? this.safeOnSurface,
      warning: warning ?? this.warning,
      warningSurface: warningSurface ?? this.warningSurface,
      warningOnSurface: warningOnSurface ?? this.warningOnSurface,
      urgent: urgent ?? this.urgent,
      urgentSurface: urgentSurface ?? this.urgentSurface,
      urgentOnSurface: urgentOnSurface ?? this.urgentOnSurface,
      cardSurface: cardSurface ?? this.cardSurface,
      canvasBackground: canvasBackground ?? this.canvasBackground,
    );
  }

  @override
  PetCareSemanticColors lerp(
    covariant ThemeExtension<PetCareSemanticColors>? other,
    double t,
  ) {
    if (other is! PetCareSemanticColors) return this;
    return PetCareSemanticColors(
      calmingTeal: Color.lerp(calmingTeal, other.calmingTeal, t)!,
      tealTint: Color.lerp(tealTint, other.tealTint, t)!,
      warmAmber: Color.lerp(warmAmber, other.warmAmber, t)!,
      safe: Color.lerp(safe, other.safe, t)!,
      safeSurface: Color.lerp(safeSurface, other.safeSurface, t)!,
      safeOnSurface: Color.lerp(safeOnSurface, other.safeOnSurface, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      warningSurface: Color.lerp(warningSurface, other.warningSurface, t)!,
      warningOnSurface:
          Color.lerp(warningOnSurface, other.warningOnSurface, t)!,
      urgent: Color.lerp(urgent, other.urgent, t)!,
      urgentSurface: Color.lerp(urgentSurface, other.urgentSurface, t)!,
      urgentOnSurface: Color.lerp(urgentOnSurface, other.urgentOnSurface, t)!,
      cardSurface: Color.lerp(cardSurface, other.cardSurface, t)!,
      canvasBackground:
          Color.lerp(canvasBackground, other.canvasBackground, t)!,
    );
  }
}

extension PetCareThemeX on BuildContext {
  PetCareSemanticColors get semanticColors =>
      Theme.of(this).extension<PetCareSemanticColors>() ??
      PetCareSemanticColors.light;

  ColorScheme get colors => Theme.of(this).colorScheme;
  TextTheme get textStyles => Theme.of(this).textTheme;
}
