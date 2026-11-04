import 'package:flutter/material.dart';

/// Semantic color tokens for Kesta / SmartTickets.
/// Supports both Dark (Obsidian / Slate) and Light (Crisp White / Slate) modes centrally.
abstract final class AppColors {
  /// Global mode flag set by `KestaApp` depending on user preference and system brightness.
  static bool isLightMode = false;

  /// Background Principal
  static Color get bg =>
      isLightMode ? const Color(0xFFF8FAFC) : const Color(0xFF0F1210);

  /// Surface / Cards
  static Color get surface =>
      isLightMode ? const Color(0xFFFFFFFF) : const Color(0xFF181D1A);

  /// Surface Elevated / Active Pill
  static Color get surfaceElevated =>
      isLightMode ? const Color(0xFFF1F5F9) : const Color(0xFF212824);

  /// Subtle Card & Row Divider
  static Color get border =>
      isLightMode ? const Color(0xFFE2E8F0) : const Color(0xFF2B342F);

  /// Input & Editable Card Border
  static Color get borderInput =>
      isLightMode ? const Color(0xFF94A3B8) : const Color(0xFF6C7A72);

  /// Primary Text
  static Color get text =>
      isLightMode ? const Color(0xFF0F172A) : const Color(0xFFF2F6F4);

  /// Secondary / Muted Text
  static Color get textMuted =>
      isLightMode ? const Color(0xFF64748B) : const Color(0xFF9CAEA4);

  /// Primary Interactive Surface / FAB / CTA — Kesta Emerald
  static const Color accent = Color(0xFF0B8457);

  /// Accent Text for Amounts & Active Labels
  static Color get accentText =>
      isLightMode ? const Color(0xFF0B8457) : const Color(0xFF38E29D);

  /// Foreground on Accent Surfaces
  static const Color onAccent = Color(0xFFFFFFFF);

  /// Semantic Danger / Delete
  static Color get danger =>
      isLightMode ? const Color(0xFFDC2626) : const Color(0xFFF87171);

  /// Semantic Success / Price Drop
  static Color get success =>
      isLightMode ? const Color(0xFF16A34A) : const Color(0xFF4ADE80);

  /// Semantic Warning / Budget Threshold
  static Color get warning =>
      isLightMode ? const Color(0xFFD97706) : const Color(0xFFFBBF24);

  /// Primary CTA Gradient (Kesta Emerald to Jade)
  static const LinearGradient primaryGradient = LinearGradient(
    colors: <Color>[Color(0xFF0D9663), Color(0xFF0B8457)],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );
}
