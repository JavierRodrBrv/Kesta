import 'package:material_ui/material_ui.dart';

/// Semantic color tokens for Kesta / SmartTickets.
/// Supports both Dark (Obsidian / Slate) and Light (Crisp White / Slate) modes centrally.
abstract final class AppColors {
  /// Continuous theme interpolation progress: `0.0` = Dark, `1.0` = Light.
  /// Allows silky 60/120fps native color morphing without frame-capture jank.
  static double lightProgress = 0.0;

  /// Global mode flag set by `KestaApp` depending on user preference and system brightness.
  static bool get isLightMode => lightProgress >= 0.5;
  static set isLightMode(bool value) => lightProgress = value ? 1.0 : 0.0;

  static Color _lerp(Color dark, Color light) {
    if (lightProgress <= 0.0) return dark;
    if (lightProgress >= 1.0) return light;
    return Color.lerp(dark, light, lightProgress)!;
  }

  /// Background Principal
  static Color get bg => _lerp(const Color(0xFF0F1210), const Color(0xFFF8FAFC));

  /// Surface / Cards
  static Color get surface =>
      _lerp(const Color(0xFF181D1A), const Color(0xFFFFFFFF));

  /// Surface Elevated / Active Pill
  static Color get surfaceElevated =>
      _lerp(const Color(0xFF212824), const Color(0xFFF1F5F9));

  /// Subtle Card & Row Divider
  static Color get border =>
      _lerp(const Color(0xFF2B342F), const Color(0xFFE2E8F0));

  /// Input & Editable Card Border
  static Color get borderInput =>
      _lerp(const Color(0xFF6C7A72), const Color(0xFF94A3B8));

  /// Primary Text
  static Color get text =>
      _lerp(const Color(0xFFF2F6F4), const Color(0xFF0F172A));

  /// Secondary / Muted Text
  static Color get textMuted =>
      _lerp(const Color(0xFF9CAEA4), const Color(0xFF64748B));

  /// Primary Interactive Surface / FAB / CTA — Kesta Emerald
  static const Color accent = Color(0xFF0B8457);

  /// Accent Text for Amounts & Active Labels
  static Color get accentText =>
      _lerp(const Color(0xFF38E29D), const Color(0xFF0B8457));

  /// Foreground on Accent Surfaces
  static const Color onAccent = Color(0xFFFFFFFF);

  /// Semantic Danger / Delete
  static Color get danger =>
      _lerp(const Color(0xFFF87171), const Color(0xFFDC2626));

  /// Semantic Success / Price Drop
  static Color get success =>
      _lerp(const Color(0xFF4ADE80), const Color(0xFF16A34A));

  /// Semantic Warning / Budget Threshold
  static Color get warning =>
      _lerp(const Color(0xFFFBBF24), const Color(0xFFD97706));

  /// Primary CTA Gradient (Kesta Emerald to Jade)
  static const LinearGradient primaryGradient = LinearGradient(
    colors: <Color>[Color(0xFF0D9663), Color(0xFF0B8457)],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );
}
