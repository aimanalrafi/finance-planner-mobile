import 'package:flutter/material.dart';

/// Fiscal Harmony palette — mirrors the web app's design tokens.
abstract final class FH {
  static const surface = Color(0xFFF8F9FF);
  static const slateSurface = Color(0xFFF8FAFC);
  static const card = Colors.white;
  static const ink = Color(0xFF0B1C30);
  static const muted = Color(0xFF45464E);
  static const faint = Color(0xFF75777F);
  static const line = Color(0xFFE2E8F0);

  static const navy = Color(0xFF0A1B3D);
  static const navyDeep = Color(0xFF060D1F);
  static const navySoft = Color(0xFF37466A);

  static const emerald = Color(0xFF059669);
  static const emeraldDeep = Color(0xFF006C49);
  static const emeraldBright = Color(0xFF10B981);
  static const mint = Color(0xFFECFDF5);
  static const mintStrong = Color(0xFF6CF8BB);

  static const amber = Color(0xFFD97706);
  static const amberBright = Color(0xFFF59E0B);
  static const amberSoft = Color(0xFFFFB95F);
  static const cream = Color(0xFFFFFBEB);

  static const chip = Color(0xFFD9E2FF);
  static const chipInk = Color(0xFF37466A);
  static const lav = Color(0xFFEFF4FF);

  static const error = Color(0xFFBA1A1A);
  static const errorLight = Color(0xFFFFDAD6);

  static const radiusCard = 16.0;
  static const radiusField = 12.0;

  /// JetBrains Mono for all money/tabular figures.
  static const TextStyle mono = TextStyle(
    fontFamily: 'JetBrainsMono',
    fontWeight: FontWeight.w500,
    letterSpacing: -0.14,
    fontFeatures: [FontFeature.tabularFigures()],
    color: ink,
  );

  static const TextStyle labelCaps = TextStyle(
    fontFamily: 'HankenGrotesk',
    fontSize: 12,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.6,
    color: faint,
  );

  static List<BoxShadow> get cardShadow => [
        BoxShadow(
          color: navy.withValues(alpha: 0.02),
          blurRadius: 4,
          offset: const Offset(0, 2),
        ),
        BoxShadow(
          color: navy.withValues(alpha: 0.04),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ];

  static BoxDecoration cardBox = BoxDecoration(
    color: card,
    borderRadius: BorderRadius.circular(radiusCard),
    border: Border.all(color: line),
    boxShadow: cardShadow,
  );

  static BoxDecoration dashedish = BoxDecoration(
    color: card,
    borderRadius: BorderRadius.circular(radiusCard),
    border: Border.all(color: const Color(0xFFC5C6CF), width: 1.5),
  );
}

ThemeData buildTheme() {
  final base = ThemeData(
    useMaterial3: true,
    fontFamily: 'HankenGrotesk',
    scaffoldBackgroundColor: FH.surface,
    colorScheme: ColorScheme.fromSeed(
      seedColor: FH.navy,
      primary: FH.navy,
      secondary: FH.emerald,
      error: FH.error,
      surface: FH.surface,
    ),
  );
  return base.copyWith(
    splashFactory: NoSplash.splashFactory,
    appBarTheme: const AppBarTheme(
      backgroundColor: FH.surface,
      foregroundColor: FH.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white.withValues(alpha: 0.95),
      indicatorColor: FH.mint,
      height: 68,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: states.contains(WidgetState.selected) ? FH.emeraldDeep : FH.muted,
        ),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color: states.contains(WidgetState.selected) ? FH.emeraldDeep : FH.muted,
        ),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: FH.navy,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(52),
        textStyle: const TextStyle(
          fontFamily: 'HankenGrotesk',
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(FH.radiusField),
        ),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: FH.slateSurface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(FH.radiusField),
        borderSide: const BorderSide(color: FH.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(FH.radiusField),
        borderSide: const BorderSide(color: FH.line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(FH.radiusField),
        borderSide: const BorderSide(color: FH.navy, width: 1.5),
      ),
    ),
  );
}
