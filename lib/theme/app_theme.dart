import 'package:flutter/material.dart';

/// 앱 전체에서 쓰는 색과 글자 크기.
/// 외부 이미지 없이 색과 도형만으로 알록달록한 느낌을 만든다.
class AppTheme {
  AppTheme._();

  static const Color cream = Color(0xFFFFF9EC);
  static const Color mint = Color(0xFFE7F8F1);
  static const Color sky = Color(0xFFE8F4FF);
  static const Color coral = Color(0xFFFF8A65);
  static const Color coralDeep = Color(0xFFF4653F);
  static const Color teal = Color(0xFF2BB6A3);
  static const Color navy = Color(0xFF2E3A59);
  static const Color softNavy = Color(0xFF6B7A99);
  static const Color sun = Color(0xFFFFC93C);
  static const Color pink = Color(0xFFFFB3C7);
  static const Color lavender = Color(0xFFB9A7F0);

  static const List<Color> rainbow = <Color>[
    Color(0xFFFF5A5F),
    Color(0xFFFF9F43),
    Color(0xFFFFD93D),
    Color(0xFF63D471),
    Color(0xFF3FA9F5),
    Color(0xFF8E7CFF),
    Color(0xFFFF6FB5),
  ];

  static ThemeData build() {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: coral,
        primary: coral,
        secondary: teal,
        surface: cream,
      ),
      scaffoldBackgroundColor: cream,
    );
    return base.copyWith(
      textTheme: base.textTheme.apply(
        bodyColor: navy,
        displayColor: navy,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
