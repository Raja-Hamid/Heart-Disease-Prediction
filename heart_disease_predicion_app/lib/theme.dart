import 'package:flutter/material.dart';

class AppColors {
  static const navy = Color(0xFF0A1D37);
  static const navyLight = Color(0xFF1E3A6E);
  static const coral = Color(0xFFFF4757);
  static const error = Color(0xFFFFB4AB);
  static const higherRisk = Color(0xFFFF9AA2);
  static const lowerRisk = Color(0xFF7BE0A3);
  static const inconclusive = Color(0xFFFFD479);
}

final _radius = BorderRadius.circular(15);

OutlineInputBorder _border(Color color, [double width = 1]) =>
    OutlineInputBorder(
      borderRadius: _radius,
      borderSide: BorderSide(color: color, width: width),
    );

final appTheme = ThemeData(
  colorScheme: ColorScheme.fromSeed(
    seedColor: AppColors.navyLight,
    brightness: Brightness.dark,
  ).copyWith(primary: Colors.white, error: AppColors.error),
  scaffoldBackgroundColor: AppColors.navy,
  appBarTheme: const AppBarTheme(
    backgroundColor: AppColors.navy,
    foregroundColor: Colors.white,
    surfaceTintColor: Colors.transparent,
    centerTitle: true,
    titleTextStyle: TextStyle(
      color: Colors.white,
      fontSize: 20,
      fontWeight: FontWeight.w600,
    ),
  ),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: Colors.white.withAlpha(25),
    labelStyle: const TextStyle(color: Colors.white70),
    helperStyle: const TextStyle(color: Colors.white70),
    suffixStyle: const TextStyle(color: Colors.white70),
    errorStyle: const TextStyle(color: AppColors.error, fontSize: 13),
    helperMaxLines: 3,
    errorMaxLines: 3,
    enabledBorder: _border(Colors.white.withAlpha(120)),
    disabledBorder: _border(Colors.white.withAlpha(60)),
    focusedBorder: _border(Colors.white, 2),
    errorBorder: _border(AppColors.error),
    focusedErrorBorder: _border(AppColors.error, 2),
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      backgroundColor: AppColors.coral,
      foregroundColor: Colors.white,
      disabledBackgroundColor: AppColors.coral.withAlpha(120),
      disabledForegroundColor: Colors.white,
      minimumSize: const Size.fromHeight(60),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
      textStyle: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
  ),
  outlinedButtonTheme: OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(
      foregroundColor: Colors.white,
      side: const BorderSide(color: Colors.white70),
      minimumSize: const Size(48, 48),
    ),
  ),
);
