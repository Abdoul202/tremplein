import 'package:flutter/material.dart';

class AppTheme {
  static const String appTitle = 'InternTrack';
  static const Locale locale = Locale('fr', 'FR');
  static const Duration debounceDuration = Duration(milliseconds: 350);

  static const Color seedColor = Color(0xFF2B4C7E);

  static ThemeData get light => _theme(Brightness.light);

  static ThemeData get dark => _theme(Brightness.dark);

  static ThemeData _theme(Brightness brightness) {
    return ThemeData(
      useMaterial3: true,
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
