import 'package:flutter/material.dart';
import 'package:marketplace_app/theme/palette.dart';

class AppTheme {
  AppTheme._();

  static ThemeData light() => _build(Palette.light, Brightness.light);
  static ThemeData dark() => _build(Palette.dark, Brightness.dark);

  static ThemeData _build(Palette p, Brightness brightness) {
    final base = brightness == Brightness.dark
        ? ColorScheme.dark(
            primary: p.blue,
            onPrimary: Colors.white,
            secondary: p.blue,
            onSecondary: Colors.white,
            error: p.red,
            onError: Colors.white,
            surface: p.card,
            onSurface: p.text,
          )
        : ColorScheme.light(
            primary: p.blue,
            onPrimary: Colors.white,
            secondary: p.blue,
            onSecondary: Colors.white,
            error: p.red,
            onError: Colors.white,
            surface: p.card,
            onSurface: p.text,
          );
    final scheme = base.copyWith(
      surfaceContainerHighest: p.field,
      onSurfaceVariant: p.muted,
      outlineVariant: p.sep,
    );

    OutlineInputBorder border(Color c, double w) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: c, width: w),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: p.bg,
      dividerColor: p.sep,
      appBarTheme: AppBarTheme(
        backgroundColor: p.bg,
        foregroundColor: p.text,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          color: p.text,
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.field,
        hintStyle: TextStyle(color: p.muted),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 16,
        ),
        border: border(Colors.transparent, 0),
        enabledBorder: border(Colors.transparent, 0),
        focusedBorder: border(p.blue, 1.2),
      ),
    );
  }
}
