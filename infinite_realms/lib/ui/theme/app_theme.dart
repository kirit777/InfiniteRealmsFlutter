import 'package:flutter/material.dart';

class AppTheme {
  AppTheme._();

  static const Color bgDark = Color(0xFF0B111E);
  static const Color panelDark = Color(0xCC131C2E);
  static const Color borderGold = Color(0x66E0B463);
  static const Color accentGold = Color(0xFFF4C96B);
  static const Color accentEmerald = Color(0xFF38B000);
  static const Color healthRed = Color(0xFFE63946);
  static const Color staminaGreen = Color(0xFF2EC4B6);
  static const Color hungerAmber = Color(0xFFF77F00);
  static const Color thirstBlue = Color(0xFF4CC9F0);

  static ThemeData get darkTheme {
    return ThemeData.dark().copyWith(
      scaffoldBackgroundColor: bgDark,
      colorScheme: const ColorScheme.dark(
        primary: accentGold,
        secondary: staminaGreen,
        surface: panelDark,
      ),
    );
  }
}