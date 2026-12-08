import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  // Brand Red & Toko Madura Palette (matching Reference UI)
  static const Color maduraRed = Color(0xFFE53935);
  static const Color maduraRedDark = Color(0xFFC62828);
  static const Color maduraRedLight = Color(0xFFFFEBEE);
  static const Color maduraYellow = Color(0xFFFFC107);
  static const Color maduraYellowBright = Color(0xFFFFEA00);
  static const Color maduraCream = Color(0xFFFFF5D6);
  static const Color maduraPeach = Color(0xFFFFF3E0);
  static const Color maduraSoftPink = Color(0xFFFFF4F5);

  // Brand Maroon / Red Primary
  static const Color primary = Color(0xFFE53935);
  static const Color primaryContainer = Color(0xFFC62828);
  static const Color onPrimary = Color(0xFFFFFFFF);
  static const Color primaryFixed = Color(0xFFFFDADB);
  static const Color primaryFixedDim = Color(0xFFFFB2B7);
  static const Color onPrimaryFixed = Color(0xFF40000E);
  static const Color onPrimaryFixedVariant = Color(0xFF8F092C);
  static const Color roseTint = Color(0xFFFFF1F2);
  static const Color roseTintSoft = Color(0xFFFEE2E2);

  // Emerald Green (Success / Revenue)
  static const Color secondary = Color(0xFF006C4A);
  static const Color emeraldPositive = Color(0xFF059669);
  static const Color onSecondary = Color(0xFFFFFFFF);
  static const Color secondaryContainer = Color(0xFF82F5C1);
  static const Color secondaryContainerSoft = Color(0xFFD1FAE5);
  static const Color onSecondaryContainer = Color(0xFF00714E);
  static const Color secondaryFixed = Color(0xFF85F8C4);

  // Warm Amber (Alert / Restock / Warning)
  static const Color tertiary = Color(0xFF613100);
  static const Color tertiaryContainer = Color(0xFF824500);
  static const Color amberWarning = Color(0xFFD97706);
  static const Color amberBg = Color(0xFFFFFBEB);
  static const Color amberBorder = Color(0xFFFEF3C7);
  static const Color tertiaryFixed = Color(0xFFFFDCC3);
  static const Color tertiaryFixedDim = Color(0xFFFFB77D);
  static const Color onTertiaryFixed = Color(0xFF2F1500);
  static const Color onTertiaryFixedVariant = Color(0xFF6E3900);

  // Error Red
  static const Color error = Color(0xFFBA1A1A);
  static const Color onError = Color(0xFFFFFFFF);
  static const Color errorContainer = Color(0xFFFFDAD6);
  static const Color onErrorContainer = Color(0xFF93000A);

  // Canvas & Surfaces
  static const Color background = Color(0xFFF7F9FB);
  static const Color surface = Color(0xFFF7F9FB);
  static const Color surfaceContainerLowest = Color(0xFFFFFFFF);
  static const Color surfaceContainerLow = Color(0xFFF2F4F6);
  static const Color surfaceContainer = Color(0xFFECEEF0);
  static const Color surfaceContainerHigh = Color(0xFFE6E8EA);
  static const Color surfaceContainerHighest = Color(0xFFE0E3E5);

  // Text & Outline
  static const Color onSurface = Color(0xFF191C1E);
  static const Color onSurfaceVariant = Color(0xFF594142);
  static const Color textMuted = Color(0xFF64748B);
  static const Color outline = Color(0xFF8C7071);
  static const Color outlineVariant = Color(0xFFE0BFC0);
  static const Color borderLight = Color(0xFFE2E8F0);

  // Inverse (Dark Drawer / Floating Cart)
  static const Color inverseSurface = Color(0xFF2D3133);
  static const Color inverseOnSurface = Color(0xFFEFF1F3);
}

class AppTheme {
  static ThemeData get lightTheme {
    final poppinsRegular = GoogleFonts.poppins(fontWeight: FontWeight.w400).fontFamily;
    final poppinsMedium = GoogleFonts.poppins(fontWeight: FontWeight.w500).fontFamily;
    final poppinsSemiBold = GoogleFonts.poppins(fontWeight: FontWeight.w600).fontFamily;
    final poppinsBold = GoogleFonts.poppins(fontWeight: FontWeight.w700).fontFamily;

    final baseTextTheme = TextTheme(
      headlineLarge: TextStyle(
        fontFamily: poppinsBold,
        fontSize: 24,
        fontWeight: FontWeight.w700,
        color: AppColors.onSurface,
        letterSpacing: -0.4,
      ),
      headlineMedium: TextStyle(
        fontFamily: poppinsBold,
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: AppColors.onSurface,
        letterSpacing: -0.2,
      ),
      headlineSmall: TextStyle(
        fontFamily: poppinsBold,
        fontSize: 16,
        fontWeight: FontWeight.w700,
        color: AppColors.onSurface,
      ),
      titleMedium: TextStyle(
        fontFamily: poppinsSemiBold,
        fontSize: 15,
        fontWeight: FontWeight.w600,
        color: AppColors.onSurface,
      ),
      bodyLarge: TextStyle(
        fontFamily: poppinsMedium,
        fontSize: 15,
        fontWeight: FontWeight.w500,
        color: AppColors.onSurface,
      ),
      bodyMedium: TextStyle(
        fontFamily: poppinsRegular,
        fontSize: 13,
        fontWeight: FontWeight.w400,
        color: AppColors.onSurface,
      ),
      bodySmall: TextStyle(
        fontFamily: poppinsRegular,
        fontSize: 12,
        fontWeight: FontWeight.w400,
        color: AppColors.onSurfaceVariant,
      ),
      labelMedium: TextStyle(
        fontFamily: poppinsMedium,
        fontSize: 12,
        fontWeight: FontWeight.w500,
        color: AppColors.onSurface,
      ),
      labelSmall: TextStyle(
        fontFamily: poppinsRegular,
        fontSize: 11,
        fontWeight: FontWeight.w400,
        color: AppColors.onSurfaceVariant,
      ),
    );

    return ThemeData(
      useMaterial3: true,
      fontFamily: poppinsRegular,
      scaffoldBackgroundColor: AppColors.background,
      colorScheme: const ColorScheme(
        brightness: Brightness.light,
        primary: AppColors.primary,
        onPrimary: AppColors.onPrimary,
        primaryContainer: AppColors.primaryContainer,
        onPrimaryContainer: AppColors.onPrimaryFixed,
        secondary: AppColors.secondary,
        onSecondary: AppColors.onSecondary,
        secondaryContainer: AppColors.secondaryContainer,
        onSecondaryContainer: AppColors.onSecondaryContainer,
        tertiary: AppColors.tertiary,
        onTertiary: Colors.white,
        error: AppColors.error,
        onError: AppColors.onError,
        surface: AppColors.surface,
        onSurface: AppColors.onSurface,
        onSurfaceVariant: AppColors.onSurfaceVariant,
        outline: AppColors.outline,
        outlineVariant: AppColors.outlineVariant,
      ),
      textTheme: baseTextTheme,
      primaryTextTheme: baseTextTheme,
      cardTheme: const CardThemeData(
        color: AppColors.surfaceContainerLowest,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(16)),
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
    );
  }
}
