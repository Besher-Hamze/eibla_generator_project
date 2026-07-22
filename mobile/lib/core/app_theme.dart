import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// ألوان شعار جامعة إيبلا الخاصة — أزرق ملكي + أبيض + رمادي داكن
class EblaColors {
  EblaColors._();

  static const royalBlue = Color(0xFF001FCC);
  static const royalBlueDark = Color(0xFF001899);
  static const royalBlueLight = Color(0xFF3D5AFE);
  static const ink = Color(0xFF1A1A1A);
  static const inkMuted = Color(0xFF5C5C5C);
  static const surface = Color(0xFFFAFBFF);
  static const white = Color(0xFFFFFFFF);
  static const primaryContainer = Color(0xFFDDE4FF);
}

class AppTheme {
  static ThemeData get light {
    const scheme = ColorScheme(
      brightness: Brightness.light,
      primary: EblaColors.royalBlue,
      onPrimary: EblaColors.white,
      primaryContainer: EblaColors.primaryContainer,
      onPrimaryContainer: EblaColors.royalBlueDark,
      secondary: EblaColors.royalBlueLight,
      onSecondary: EblaColors.white,
      secondaryContainer: Color(0xFFE8EDFF),
      onSecondaryContainer: EblaColors.royalBlueDark,
      surface: EblaColors.surface,
      onSurface: EblaColors.ink,
      error: Color(0xFFB3261E),
      onError: EblaColors.white,
      outline: Color(0xFFB8C4E8),
      shadow: Colors.black26,
      surfaceTint: EblaColors.royalBlue,
    );

    final base = GoogleFonts.tajawalTextTheme();

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: EblaColors.surface,
      textTheme: base.apply(bodyColor: EblaColors.ink, displayColor: EblaColors.ink),
      appBarTheme: AppBarTheme(
        centerTitle: true,
        elevation: 0,
        scrolledUnderElevation: 2,
        backgroundColor: EblaColors.royalBlue,
        foregroundColor: EblaColors.white,
        iconTheme: const IconThemeData(color: EblaColors.white),
        titleTextStyle: GoogleFonts.tajawal(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: EblaColors.white,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: EblaColors.white,
        indicatorColor: EblaColors.primaryContainer,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return GoogleFonts.tajawal(fontSize: 12, fontWeight: FontWeight.w700, color: EblaColors.royalBlue);
          }
          return GoogleFonts.tajawal(fontSize: 12, color: EblaColors.inkMuted);
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const IconThemeData(color: EblaColors.royalBlue);
          }
          return const IconThemeData(color: EblaColors.inkMuted);
        }),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: EblaColors.royalBlue,
          foregroundColor: EblaColors.white,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: GoogleFonts.tajawal(fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: EblaColors.royalBlue,
          side: const BorderSide(color: EblaColors.royalBlue),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: EblaColors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFB8C4E8)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: EblaColors.royalBlue, width: 2),
        ),
        labelStyle: GoogleFonts.tajawal(color: EblaColors.inkMuted),
      ),
      cardTheme: CardThemeData(
        color: EblaColors.white,
        elevation: 1,
        shadowColor: EblaColors.royalBlue.withValues(alpha: 0.08),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: EblaColors.royalBlue,
        foregroundColor: EblaColors.white,
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: EblaColors.royalBlue),
      dividerTheme: const DividerThemeData(color: Color(0xFFE2E8F7)),
    );
  }
}
