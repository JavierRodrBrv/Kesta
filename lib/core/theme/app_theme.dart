import 'package:material_ui/material_ui.dart';
import 'app_colors.dart';

/// Typography scale and ThemeData for Kesta.
abstract final class AppTextStyles {
  static const String fontFamilySans = 'Plus Jakarta Sans';
  static const String fontFamilyMono = 'JetBrains Mono';

  static TextStyle get xs => TextStyle(
        fontSize: 12,
        height: 16 / 12,
        fontWeight: FontWeight.w500,
        color: AppColors.textMuted,
      );

  static TextStyle get sm => TextStyle(
        fontSize: 14,
        height: 20 / 14,
        fontWeight: FontWeight.w400,
        color: AppColors.text,
      );

  static TextStyle get smMedium => TextStyle(
        fontSize: 14,
        height: 20 / 14,
        fontWeight: FontWeight.w600,
        color: AppColors.text,
      );

  static TextStyle get base => TextStyle(
        fontSize: 16,
        height: 24 / 16,
        fontWeight: FontWeight.w500,
        color: AppColors.text,
      );

  static TextStyle get baseSemiBold => TextStyle(
        fontSize: 16,
        height: 24 / 16,
        fontWeight: FontWeight.w600,
        color: AppColors.text,
      );

  static TextStyle get amountAccent => TextStyle(
        fontSize: 16,
        height: 24 / 16,
        fontWeight: FontWeight.w700,
        color: AppColors.accentText,
        fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
      );

  static TextStyle get lg => TextStyle(
        fontSize: 20,
        height: 28 / 20,
        fontWeight: FontWeight.w600,
        color: AppColors.text,
      );

  static TextStyle get xl => TextStyle(
        fontSize: 26,
        height: 32 / 26,
        fontWeight: FontWeight.w700,
        color: AppColors.text,
      );

  static TextStyle get display => TextStyle(
        fontSize: 36,
        height: 42 / 36,
        fontWeight: FontWeight.w700,
        color: AppColors.text,
      );
}

abstract final class AppTheme {
  static ThemeData get dark {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: const Color(0xFF0F1210),
      colorScheme: const ColorScheme.dark(
        surface: Color(0xFF181D1A),
        primary: AppColors.accent,
        onPrimary: AppColors.onAccent,
        secondary: Color(0xFF38E29D),
        error: Color(0xFFF87171),
      ),
      dividerColor: const Color(0xFF2B342F),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFF0F1210),
        foregroundColor: Color(0xFFF2F6F4),
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: Color(0xFFF2F6F4),
        ),
      ),
    );
  }

  static ThemeData get light {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: const Color(0xFFF8FAFC),
      colorScheme: const ColorScheme.light(
        surface: Color(0xFFFFFFFF),
        primary: AppColors.accent,
        onPrimary: AppColors.onAccent,
        secondary: Color(0xFF0B8457),
        error: Color(0xFFDC2626),
      ),
      dividerColor: const Color(0xFFE2E8F0),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          selectedBackgroundColor: AppColors.accent,
          selectedForegroundColor: AppColors.onAccent,
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFFF8FAFC),
        foregroundColor: Color(0xFF0F172A),
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: Color(0xFF0F172A),
        ),
      ),
    );
  }
}
