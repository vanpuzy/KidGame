import 'package:flutter/material.dart';

class AppColors {
  static const green = Color(0xFF58CC02);
  static const greenDark = Color(0xFF58A700);
  static const greenLight = Color(0xFFD7FFB8);
  static const blue = Color(0xFF1CB0F6);
  static const blueDark = Color(0xFF1899D6);
  static const blueLight = Color(0xFFDDF4FF);
  static const blueBorder = Color(0xFF84D8FF);
  static const red = Color(0xFFFF4B4B);
  static const redDark = Color(0xFFEA2B2B);
  static const redLight = Color(0xFFFFDFE0);
  static const orange = Color(0xFFFF9600);
  static const orangeDark = Color(0xFFCD7900);
  static const yellow = Color(0xFFFFC800);
  static const yellowDark = Color(0xFFE5A500);
  static const purple = Color(0xFFCE82FF);
  static const purpleDark = Color(0xFFA568CC);
  static const pink = Color(0xFFFF86D0);
  static const pinkDark = Color(0xFFE066B0);
  static const teal = Color(0xFF00CD9C);
  static const tealDark = Color(0xFF00A57D);
  static const grey = Color(0xFFE5E5E5);
  static const greyMid = Color(0xFFCECECE);
  static const greyDark = Color(0xFFAFAFAF);
  static const text = Color(0xFF4B4B4B);
  static const textLight = Color(0xFF777777);
}

/// Bundled fonts for emoji and symbols, tried after Nunito. Keeps the web app
/// from downloading fallback fonts from fonts.gstatic.com.
const fontFallback = ['NotoColorEmoji', 'NotoSansMath', 'NotoSansSymbols2'];

ThemeData buildTheme() {
  final base = ThemeData(
    useMaterial3: true,
    fontFamily: 'Nunito',
    fontFamilyFallback: fontFallback,
    colorSchemeSeed: AppColors.green,
    scaffoldBackgroundColor: Colors.white,
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(
      fontFamily: 'Nunito',
      fontFamilyFallback: fontFallback,
      bodyColor: AppColors.text,
      displayColor: AppColors.text,
    ),
  );
}

/// True when the string has no letters or digits (i.e. it is emoji/symbols).
bool isEmojiText(String s) => !RegExp(r'[0-9A-Za-zÀ-ỹĐđ]').hasMatch(s);

String capitalize(String s) =>
    s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
