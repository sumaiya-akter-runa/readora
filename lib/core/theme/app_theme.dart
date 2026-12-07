import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../constants/app_colors.dart';

/// Light + dark theme. Font: Poppins for English, Hind Siliguri for Bangla.
class AppTheme {
  AppTheme._();

  static ThemeData light(String lang) => _build(Brightness.light, lang);
  static ThemeData dark(String lang) => _build(Brightness.dark, lang);

  static ThemeData _build(Brightness b, String lang) {
    final dark = b == Brightness.dark;
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: b,
    ).copyWith(
      primary: dark ? AppColors.lavender : AppColors.primary,
      onPrimary: dark ? AppColors.deepIndigo : Colors.white,
      surface: dark ? AppColors.darkCard : Colors.white,
      onSurface: dark ? AppColors.darkText : AppColors.textPrimary,
    );
    final base = ThemeData(useMaterial3: true, colorScheme: scheme);
    final raw = lang == 'bn'
        ? GoogleFonts.hindSiliguriTextTheme(base.textTheme)
        : GoogleFonts.poppinsTextTheme(base.textTheme);
    final text = raw.apply(
      bodyColor: scheme.onSurface,
      displayColor: scheme.onSurface,
    );

    return base.copyWith(
      scaffoldBackgroundColor:
          dark ? AppColors.darkBackground : AppColors.pageBackground,
      textTheme: text,
      primaryTextTheme: text,
      pageTransitionsTheme: const PageTransitionsTheme(builders: {
        TargetPlatform.android: ZoomPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      }),
      appBarTheme: AppBarTheme(
        backgroundColor: dark ? AppColors.darkCard : AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: text.titleLarge?.copyWith(
          color: Colors.white,
          fontWeight: FontWeight.w600,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: dark ? AppColors.darkCard : Colors.white,
        indicatorColor: dark
            ? AppColors.violet.withOpacity(0.35)
            : AppColors.chipBackground,
        elevation: 8,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.violet,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: text.titleMedium?.copyWith(fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}

/// Small helpers so screens stay short.
extension ThemeX on BuildContext {
  ColorScheme get cs => Theme.of(this).colorScheme;
  bool get isDark => Theme.of(this).brightness == Brightness.dark;
  Color get muted => cs.onSurface.withOpacity(0.62);
  Color get hairline => cs.onSurface.withOpacity(0.10);
}
