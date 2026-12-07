import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// ThriftMate design system — "warm boutique" look.
///
/// Cream paper background, terracotta primary and espresso ink, paired with
/// Fraunces serif headings for the pre-loved / curated feel. The older token
/// names (primary, darkAccent, textDark ...) are kept as aliases so every
/// existing screen picks up the palette without being rewritten.
class AppColors {
  // Core palette
  static const Color canvas = Color(0xFFFAF6EE); // warm paper
  static const Color surface = Color(0xFFFFFFFF);
  static const Color ink = Color(0xFF241D17); // espresso text
  static const Color forest = Color(0xFFB5552E); // terracotta primary
  static const Color forestDeep = Color(0xFF8E3F1F); // pressed / gradients
  static const Color clay = Color(0xFF2B211B); // espresso accent, sell action
  static const Color mustard = Color(0xFFDFA64B); // warm highlight
  static const Color sage = Color(0xFF8C9B78); // olive chips
  static const Color line = Color(0xFFEADFD0); // warm hairlines
  static const Color sand = Color(0xFFF3EADC); // fill / placeholders
  static const Color muted = Color(0xFF7B6A5D); // secondary text
  static const Color success = Color(0xFF3F7D5C);
  static const Color error = Color(0xFFB23B2E);

  // Legacy aliases used across the project
  static const Color primary = forest;
  static const Color primaryDark = forestDeep;
  static const Color secondary = sage;
  static const Color accent = mustard;
  static const Color darkAccent = clay;
  static const Color background = canvas;
  static const Color textDark = ink;
  static const Color textMuted = muted;
  static const Color border = line;
  static const Color fill = sand;

  static const List<BoxShadow> cardShadow = [
    BoxShadow(
      color: Color(0x12000000),
      blurRadius: 24,
      offset: Offset(0, 10),
    ),
  ];
}

class AppTheme {
  static ThemeData get theme {
    final base = ThemeData(useMaterial3: true);
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.forest,
      primary: AppColors.forest,
      onPrimary: Colors.white,
      secondary: AppColors.clay,
      onSecondary: Colors.white,
      tertiary: AppColors.mustard,
      error: AppColors.error,
      surface: AppColors.surface,
      onSurface: AppColors.ink,
      outline: AppColors.line,
      outlineVariant: AppColors.line,
    );

    final text = base.textTheme;
    TextStyle display(
      double size, {
      FontWeight weight = FontWeight.w700,
      double height = 1.15,
      Color color = AppColors.ink,
      double letterSpacing = -0.6,
    }) =>
        GoogleFonts.fraunces(
          fontSize: size,
          fontWeight: weight,
          height: height,
          color: color,
          letterSpacing: letterSpacing,
        );
    TextStyle sans(
      double size, {
      FontWeight weight = FontWeight.w400,
      double height = 1.5,
      Color color = AppColors.ink,
      double letterSpacing = 0,
    }) =>
        GoogleFonts.dmSans(
          fontSize: size,
          fontWeight: weight,
          height: height,
          color: color,
          letterSpacing: letterSpacing,
        );

    return base.copyWith(
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.canvas,
      textTheme: text.copyWith(
        displayLarge:
            display(44, weight: FontWeight.w800, height: 1.05, letterSpacing: -1.4),
        displayMedium:
            display(38, weight: FontWeight.w800, height: 1.08, letterSpacing: -1.2),
        headlineLarge:
            display(32, weight: FontWeight.w800, letterSpacing: -1.0),
        headlineMedium:
            display(27, weight: FontWeight.w700, letterSpacing: -0.8),
        headlineSmall:
            display(22, weight: FontWeight.w700, letterSpacing: -0.5),
        titleLarge: display(20, weight: FontWeight.w700, letterSpacing: -0.4),
        titleMedium:
            display(17, weight: FontWeight.w600, letterSpacing: -0.2),
        titleSmall:
            display(13.5, weight: FontWeight.w600, letterSpacing: 0.2),
        bodyLarge: sans(15.5, height: 1.6),
        bodyMedium: sans(14, color: AppColors.muted),
        bodySmall: sans(12.5, color: AppColors.muted),
        labelLarge: sans(15, weight: FontWeight.w600, height: 1.2),
        labelMedium: sans(12, weight: FontWeight.w600, letterSpacing: 0.6),
        labelSmall: sans(11, weight: FontWeight.w500, letterSpacing: 0.4),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.canvas,
        surfaceTintColor: Colors.transparent,
        foregroundColor: AppColors.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: display(20, weight: FontWeight.w700),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.forest,
          foregroundColor: Colors.white,
          disabledBackgroundColor: AppColors.sage.withValues(alpha: 0.5),
          disabledForegroundColor: Colors.white70,
          minimumSize: const Size.fromHeight(52),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: sans(15.5, weight: FontWeight.w600, height: 1.2),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.forest,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: sans(15.5, weight: FontWeight.w600, height: 1.2),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.forest,
          minimumSize: const Size.fromHeight(52),
          side: const BorderSide(color: AppColors.forest, width: 1.4),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: sans(15.5, weight: FontWeight.w600, height: 1.2),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.forest,
          textStyle: sans(14, weight: FontWeight.w600),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.forest, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.error, width: 1.2),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.error, width: 1.6),
        ),
        hintStyle: sans(14, color: AppColors.muted),
        labelStyle: sans(14, color: AppColors.muted),
        floatingLabelStyle: sans(13.5, color: AppColors.forest),
        prefixIconColor: AppColors.muted,
        suffixIconColor: AppColors.muted,
      ),
      cardTheme: CardThemeData(
        color: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.line),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.line,
        thickness: 1,
        space: 1,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.surface,
        selectedColor: AppColors.forest,
        disabledColor: AppColors.sand,
        labelStyle: sans(13, weight: FontWeight.w500),
        secondaryLabelStyle:
            sans(13, weight: FontWeight.w600, color: Colors.white),
        side: const BorderSide(color: AppColors.line),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(40),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        showDragHandle: false,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.ink,
        contentTextStyle: sans(13.5, color: AppColors.canvas),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
        ),
        titleTextStyle: display(20, weight: FontWeight.w700),
        contentTextStyle: sans(14, color: AppColors.muted),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: AppColors.forest,
        unselectedLabelColor: AppColors.muted,
        indicatorColor: AppColors.forest,
        dividerColor: AppColors.line,
        labelStyle: sans(13.5, weight: FontWeight.w600),
        unselectedLabelStyle: sans(13.5, weight: FontWeight.w500),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppColors.forest,
        foregroundColor: Colors.white,
        elevation: 2,
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.forest,
      ),
    );
  }
}
