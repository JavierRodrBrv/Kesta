import 'package:material_ui/material_ui.dart';

/// Spacing, radius, layout, and motion tokens for Kesta.
/// Synchronized 1:1 with `replica/design/tokens.json`.
abstract final class AppTokens {
  // Spacing scale (4px base grid)
  static const double space0 = 0;
  static const double space4 = 4;
  static const double space8 = 8;
  static const double space12 = 12;
  static const double space16 = 16;
  static const double space20 = 20;
  static const double space24 = 24;
  static const double space32 = 32;
  static const double space40 = 40;
  static const double space44 = 44;
  static const double space48 = 48;
  static const double space64 = 64;

  // Border Radius
  static const double radiusSm = 8;
  static const double radiusMd = 14;
  static const double radiusLg = 20;
  static const double radiusXl = 28;
  static const double radiusPill = 999;

  static const BorderRadius borderSm = BorderRadius.all(Radius.circular(radiusSm));
  static const BorderRadius borderMd = BorderRadius.all(Radius.circular(radiusMd));
  static const BorderRadius borderLg = BorderRadius.all(Radius.circular(radiusLg));
  static const BorderRadius borderXl = BorderRadius.all(Radius.circular(radiusXl));
  static const BorderRadius borderPill = BorderRadius.all(Radius.circular(radiusPill));

  // Responsive Breakpoints & Layout
  static const double breakpointMobile = 600;
  static const double maxContentWidth = 840;
  static const double dockHeight = 64;
  static const double headerHeight = 56;

  // Motion
  static const Duration motionFast = Duration(milliseconds: 120);
  static const Duration motionBase = Duration(milliseconds: 220);
  static const Curve motionCurve = Curves.easeOutCubic;
}
