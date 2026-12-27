import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  static const Color warmIvory = Color(0xFFFAF8F3);
  static const Color cream = Color(0xFFF2EDE5);
  static const Color softBeige = Color(0xFFE8DFD2);
  static const Color cardSurface = Color(0xFFFFFFFF);
  static const Color caramelOrange = Color(0xFFD99035);
  static const Color darkBrown = Color(0xFF382719);
  static const Color mutedBrown = Color(0xFF574333);
  static const Color mutedOlive = Color(0xFF85894A);
  static const Color caramelSoft = Color(0xFFFFEEDF);
  static const Color caramelRing = Color(0xFFFFB868);
  static const Color oliveSoft = Color(0xFFF2F6AC);
  static const Color outline = Color(0xFFBBA897);
  static const Color alertRed = Color(0xFFBA1A1A);
  static const Color successOlive = Color(0xFF5E6227);

  static const Color primaryTerracotta = caramelOrange;
  static const Color secondaryAmber = caramelOrange;
  static const Color sageGreen = mutedOlive;
  static const Color warmCream = warmIvory;
  static const Color charcoal = darkBrown;
  static const Color mutedText = mutedBrown;

  static TextStyle displayFont({
    double fontSize = 30,
    FontWeight fontWeight = FontWeight.w600,
    FontStyle fontStyle = FontStyle.normal,
    Color color = darkBrown,
    double? letterSpacing,
  }) {
    return GoogleFonts.gelasio(
      fontSize: fontSize,
      fontWeight: fontWeight,
      fontStyle: fontStyle,
      color: color,
      letterSpacing: letterSpacing,
    );
  }

  static TextStyle timerFont({
    double fontSize = 40,
    FontWeight fontWeight = FontWeight.w700,
    Color color = darkBrown,
  }) {
    return GoogleFonts.splineSansMono(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  static ThemeData lightTheme() {
    final baseTextTheme = GoogleFonts.latoTextTheme().apply(
      bodyColor: darkBrown,
      displayColor: darkBrown,
    );

    final colorScheme = ColorScheme.fromSeed(
      seedColor: caramelOrange,
      brightness: Brightness.light,
      surface: warmIvory,
    ).copyWith(
      primary: caramelOrange,
      onPrimary: const Color(0xFF2B1700),
      secondary: mutedOlive,
      onSecondary: const Color(0xFF1B1D00),
      tertiary: mutedOlive,
      surface: warmIvory,
      onSurface: darkBrown,
      surfaceContainerLowest: cardSurface,
      surfaceContainer: cream,
      surfaceContainerHigh: softBeige,
      outline: outline,
      outlineVariant: softBeige,
      error: alertRed,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: warmIvory,
      textTheme: baseTextTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: warmIvory,
        foregroundColor: darkBrown,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: GoogleFonts.gelasio(
          color: darkBrown,
          fontSize: 22,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.25,
        ),
      ),
      cardTheme: CardTheme(
        color: cardSurface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: softBeige, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: cardSurface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: softBeige),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: softBeige),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: caramelOrange, width: 1.8),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: darkBrown,
          foregroundColor: Colors.white,
          shape: const StadiumBorder(),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          textStyle: GoogleFonts.lato(
            fontWeight: FontWeight.w700,
            fontSize: 15,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: darkBrown,
          side: const BorderSide(color: softBeige),
          shape: const StadiumBorder(),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: cardSurface,
        indicatorColor: caramelSoft,
        elevation: 0,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return GoogleFonts.lato(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: selected ? darkBrown : mutedBrown,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? caramelOrange : mutedBrown,
          );
        }),
      ),
    );
  }
}
