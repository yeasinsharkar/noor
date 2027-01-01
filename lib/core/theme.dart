import 'package:flutter/material.dart';

/// NOOR visual identity: emerald green + white + subtle gold, Material 3.
const emerald = Color(0xFF0B6E4F);
const emeraldDeep = Color(0xFF074C36);
const gold = Color(0xFFC9A227);

ThemeData noorTheme(Brightness brightness) {
  final scheme = ColorScheme.fromSeed(
    seedColor: emerald,
    brightness: brightness,
    primary: brightness == Brightness.light ? emerald : const Color(0xFF4CC9A0),
    secondary: gold,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor:
        brightness == Brightness.light ? const Color(0xFFF7FAF8) : null,
    appBarTheme: AppBarTheme(
      backgroundColor: brightness == Brightness.light ? emerald : null,
      foregroundColor: brightness == Brightness.light ? Colors.white : null,
      centerTitle: false,
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: scheme.outlineVariant),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      indicatorColor: scheme.primaryContainer,
      labelTextStyle: WidgetStateProperty.all(
          const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
    ),
    chipTheme: ChipThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
  );
}
