import 'package:flutter/material.dart';

class AppTheme {
  static const String appTitle = 'InternTrack';
  static const Locale locale = Locale('fr', 'FR');
  static const Duration debounceDuration = Duration(milliseconds: 350);

  static ThemeData get light => ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: const Color(0xFF2B4C7E),
      brightness: Brightness.light,
    ),
    inputDecorationTheme: const InputDecorationTheme(
      border: OutlineInputBorder(),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
    ),
  );
}
