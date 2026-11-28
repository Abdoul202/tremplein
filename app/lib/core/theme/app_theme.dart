import 'package:flutter/material.dart';

class AppTheme {
  static const String appTitle = 'InternTrack';
  static const Locale locale = Locale('fr', 'FR');
  static const Duration debounceDuration = Duration(milliseconds: 350);

  /// Skill-recommended professional blue (ui-ux-pro-max design system).
  static const Color seedColor = Color(0xFF0369A1);

  /// Semantic success green for positive statuses (skill accent color).
  static const Color successColor = Color(0xFF16A34A);

  static const String fontFamily = 'Atkinson Hyperlegible';

  static ThemeData get light => _theme(Brightness.light);

  static ThemeData get dark => _theme(Brightness.dark);

  static ThemeData _theme(Brightness brightness) {
    return ThemeData(
      useMaterial3: true,
      fontFamily: fontFamily,
      colorScheme: ColorScheme.fromSeed(
        seedColor: seedColor,
        brightness: brightness,
      ),
      inputDecorationTheme: const InputDecorationTheme(
        border: OutlineInputBorder(),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
      ),
    );
  }
}
