import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../config/colors.dart';

/// Builds the global Material 3 theme used by every page.
class AppTheme {
  static const background = ZhishiColors.background;
  static const primary = ZhishiColors.primary;
  static const secondary = ZhishiColors.secondary;
  static const success = ZhishiColors.success;
  static const error = ZhishiColors.error;
  static const card = ZhishiColors.card;
  static const ink = ZhishiColors.title;
  static const mint = ZhishiColors.mint;
  static const sky = ZhishiColors.sky;

  /// Returns a light theme generated from the Material 3 seed color.
  static ThemeData light(Color seedColor) {
    final effectiveSeed = seedColor;
    final colorScheme = ColorScheme.fromSeed(
      seedColor: effectiveSeed,
      brightness: Brightness.light,
      surface: card,
      error: error,
    ).copyWith(
      primary: effectiveSeed,
      secondary: secondary,
      surface: card,
      onSurface: ink,
      outline: ZhishiColors.line,
    );

    final fontTheme = GoogleFonts.notoSansScTextTheme();
    final baseTextTheme = fontTheme.copyWith(
      headlineMedium: fontTheme.headlineMedium?.copyWith(
          fontSize: 28, height: 1.5, fontWeight: FontWeight.w800, color: ink),
      headlineSmall: fontTheme.headlineSmall?.copyWith(
          fontSize: 24, height: 1.5, fontWeight: FontWeight.w800, color: ink),
      titleLarge: fontTheme.titleLarge?.copyWith(
          fontSize: 24, height: 1.5, fontWeight: FontWeight.w800, color: ink),
      titleMedium: fontTheme.titleMedium?.copyWith(
          fontSize: 18, height: 1.5, fontWeight: FontWeight.w700, color: ink),
      titleSmall: fontTheme.titleSmall?.copyWith(
          fontSize: 16, height: 1.5, fontWeight: FontWeight.w700, color: ink),
      bodyLarge:
          fontTheme.bodyLarge?.copyWith(fontSize: 16, height: 1.5, color: ink),
      bodyMedium:
          fontTheme.bodyMedium?.copyWith(fontSize: 16, height: 1.5, color: ink),
      bodySmall: fontTheme.bodySmall
          ?.copyWith(fontSize: 13, height: 1.5, color: ZhishiColors.auxiliary),
      labelLarge: fontTheme.labelLarge?.copyWith(
          fontSize: 13, height: 1.5, fontWeight: FontWeight.w700, color: ink),
      labelMedium: fontTheme.labelMedium?.copyWith(
          fontSize: 13, height: 1.5, fontWeight: FontWeight.w600, color: ink),
      labelSmall: fontTheme.labelSmall
          ?.copyWith(fontSize: 13, height: 1.5, color: ZhishiColors.auxiliary),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: background,
      textTheme: baseTextTheme,
      dividerColor: ZhishiColors.line,
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        foregroundColor: ink,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: baseTextTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w700,
          color: ink,
        ),
      ),
      cardTheme: CardThemeData(
        color: card,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(ZhishiRadii.card)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: effectiveSeed,
          foregroundColor: Colors.white,
          minimumSize: const Size(48, 48),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(ZhishiRadii.button)),
          padding: const EdgeInsets.symmetric(
              horizontal: ZhishiSpacing.lg, vertical: ZhishiSpacing.md),
          textStyle: baseTextTheme.labelLarge,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: effectiveSeed,
          elevation: 0,
          shadowColor: effectiveSeed.withValues(alpha: 0.16),
          minimumSize: const Size(48, 48),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(ZhishiRadii.button)),
          padding: const EdgeInsets.symmetric(
              horizontal: ZhishiSpacing.lg, vertical: ZhishiSpacing.md),
          textStyle: baseTextTheme.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: effectiveSeed,
          side: BorderSide(color: effectiveSeed.withValues(alpha: 0.35)),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(ZhishiRadii.button)),
          padding: const EdgeInsets.symmetric(
              horizontal: ZhishiSpacing.md, vertical: ZhishiSpacing.sm),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(ZhishiRadii.button),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(ZhishiRadii.button),
          borderSide: const BorderSide(color: ZhishiColors.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(ZhishiRadii.button),
          borderSide: BorderSide(color: effectiveSeed, width: 1.5),
        ),
        labelStyle: baseTextTheme.bodySmall,
        hintStyle: baseTextTheme.bodySmall,
        contentPadding: const EdgeInsets.all(ZhishiSpacing.md),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: Colors.white,
        selectedColor: effectiveSeed.withValues(alpha: 0.14),
        labelStyle: baseTextTheme.labelMedium,
        secondaryLabelStyle:
            baseTextTheme.labelMedium?.copyWith(color: effectiveSeed),
        side: const BorderSide(color: ZhishiColors.line),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(ZhishiRadii.button)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.white,
        indicatorColor: effectiveSeed.withValues(alpha: 0.14),
        indicatorShape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(ZhishiRadii.button)),
        labelTextStyle: WidgetStateProperty.all(
          baseTextTheme.labelMedium?.copyWith(fontWeight: FontWeight.w600),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(ZhishiRadii.card)),
      ),
    );
  }
}
