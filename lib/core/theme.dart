import 'package:flutter/material.dart';

/// One place for colours, spacing and component shapes.
///
/// Screens never hard-code a colour; they read it from the theme so the whole
/// app can be restyled from here.
class AppTheme {
  const AppTheme._();

  // Minimalist palette: black for structure, white for space, red as the one
  // accent (calls to action, Late, errors).
  static const Color ink = Color(0xFF111111);
  static const Color red = Color(0xFFD32F2F);
  static const Color _canvas = Colors.white;
  static const Color _line = Color(0xFFE4E4E4);
  static const Color _muted = Color(0xFF6B6B6B);

  /// Black for Present, red for Late, grey for Excused.
  static const Color success = ink;
  static const Color warning = red;
  static const Color neutral = Color(0xFF8A8A8A);

  static ThemeData light() {
    final ColorScheme scheme = ColorScheme.fromSeed(
      seedColor: ink,
      brightness: Brightness.light,
    ).copyWith(
      primary: ink,
      onPrimary: Colors.white,
      primaryContainer: const Color(0xFFF2F2F2),
      onPrimaryContainer: ink,
      secondary: red,
      onSecondary: Colors.white,
      tertiary: red,
      error: red,
      onError: Colors.white,
      errorContainer: const Color(0xFFFDECEC),
      onErrorContainer: const Color(0xFF8E1B1B),
      surface: Colors.white,
      onSurface: ink,
      onSurfaceVariant: _muted,
      surfaceTint: Colors.transparent,
      outline: const Color(0xFFBDBDBD),
      outlineVariant: _line,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: _canvas,
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: red,
        foregroundColor: Colors.white,
        elevation: 0,
        highlightElevation: 0,
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: red),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: red),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith(
            (Set<WidgetState> states) =>
                states.contains(WidgetState.selected) ? ink : Colors.white,
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (Set<WidgetState> states) =>
                states.contains(WidgetState.selected) ? Colors.white : ink,
          ),
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: _canvas,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: scheme.onSurface,
        ),
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.5)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.primary, width: 1.6),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant.withValues(alpha: 0.6),
        space: 1,
        thickness: 1,
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}

/// Consistent gaps, so screens do not invent their own numbers.
class Gaps {
  const Gaps._();

  static const SizedBox h4 = SizedBox(height: 4);
  static const SizedBox h8 = SizedBox(height: 8);
  static const SizedBox h12 = SizedBox(height: 12);
  static const SizedBox h16 = SizedBox(height: 16);
  static const SizedBox h24 = SizedBox(height: 24);
  static const SizedBox h32 = SizedBox(height: 32);
  static const SizedBox w8 = SizedBox(width: 8);
  static const SizedBox w12 = SizedBox(width: 12);
  static const EdgeInsets page = EdgeInsets.fromLTRB(20, 8, 20, 24);
}
