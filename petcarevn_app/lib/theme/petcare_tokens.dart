import 'package:material_ui/material_ui.dart';

/// Spacing, shape, elevation, and motion tokens for PetCare VN.
abstract final class PetCareSpacing {
  static const double gutterXs = 4;
  static const double gutterSm = 8;
  static const double gutterMd = 12;
  static const double gutterLg = 16;
  static const double gutterXl = 24;
  static const double section = 24;
  static const double pageMargin = 16;

  /// Required scrollable bottom clearance for fixed 4-tab bar + floating OCR FAB.
  static const double bottomNavClearance = 96;

  /// Mobile-first single-column viewport constraint (390px baseline).
  static const double maxMobileWidth = 430;
}

abstract final class PetCareRadii {
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double full = 9999;

  static final BorderRadius smBorder = BorderRadius.circular(sm);
  static final BorderRadius mdBorder = BorderRadius.circular(md);
  static final BorderRadius lgBorder = BorderRadius.circular(lg);
  static final BorderRadius xlBorder = BorderRadius.circular(xl);
  static final BorderRadius fullBorder = BorderRadius.circular(full);
}

abstract final class PetCareShadows {
  /// Subtle diffused ambient shadow for crisp white cards on #F8FAFC canvas.
  static const List<BoxShadow> ambientCard = [
    BoxShadow(
      color: Color(0x0A0F172A), // rgba(15, 23, 42, 0.04)
      blurRadius: 12,
      offset: Offset(0, 2),
    ),
  ];

  /// Darker subtle shadow for dark mode cards.
  static const List<BoxShadow> ambientCardDark = [
    BoxShadow(
      color: Color(0x33000000),
      blurRadius: 12,
      offset: Offset(0, 2),
    ),
  ];

  /// Lifted teal-tinted shadow for the central floating OCR scan button.
  static const List<BoxShadow> ocrFab = [
    BoxShadow(
      color: Color(0x470D9488), // rgba(13, 148, 136, 0.28)
      blurRadius: 16,
      offset: Offset(0, 6),
    ),
  ];
}

abstract final class PetCareMotion {
  static const Duration stateChange = Duration(milliseconds: 120);
  static const Curve stateChangeCurve = Curves.easeOut;

  static const Duration surfaceEnter = Duration(milliseconds: 240);
  static const Curve surfaceEnterCurve = Cubic(0.2, 0, 0, 1);

  static const Duration surfaceExit = Duration(milliseconds: 160);
  static const Curve surfaceExitCurve = Cubic(0.3, 0, 1, 1);
}
