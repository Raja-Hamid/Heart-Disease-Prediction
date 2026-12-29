import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// The colours of an ECG print-out: dark ink on a rose grid.
class AppColors {
  static const page = Color(0xFFFFFFFF);
  static const paper = Color(0xFFFDF0F2);
  static const gridMinor = Color(0xFFF8DDE2);
  static const gridMajor = Color(0xFFEFBCC6);

  static const ink = Color(0xFF1B2140);
  static const inkSoft = Color(0xFF555B78);
  static const outline = Color(0xFF8288A3);

  // Only for results and errors, so that colour always carries a meaning.
  static const higherRisk = Color(0xFFB3123A);
  static const lowerRisk = Color(0xFF0B6B57);
  static const inconclusive = Color(0xFF8A5200);
}

class AppFonts {
  static const family = 'Atkinson Hyperlegible Next';
}

class AppText {
  static const display = TextStyle(
    fontSize: 40,
    height: 1.05,
    letterSpacing: -0.8,
    fontWeight: FontWeight.w800,
  );
  static const section = TextStyle(
    fontSize: 24,
    height: 1.2,
    letterSpacing: -0.3,
    fontWeight: FontWeight.w800,
  );
  static const label = TextStyle(
    fontSize: 17,
    height: 1.3,
    fontWeight: FontWeight.w600,
  );
  static const lead = TextStyle(fontSize: 18, height: 1.45);
  static const body = TextStyle(fontSize: 16, height: 1.45);
  static const note = TextStyle(
    fontSize: 15,
    height: 1.4,
    color: AppColors.inkSoft,
  );
}

/// Lets the page show through behind the system's own bars.
final systemBars = SystemUiOverlayStyle.dark.copyWith(
  statusBarColor: Colors.transparent,
  systemNavigationBarColor: AppColors.page,
  systemNavigationBarIconBrightness: Brightness.dark,
);

OutlineInputBorder _border(Color color, [double width = 1]) =>
    OutlineInputBorder(
      borderRadius: BorderRadius.circular(6),
      borderSide: BorderSide(color: color, width: width),
    );

const _buttonText = TextStyle(
  fontFamily: AppFonts.family,
  fontSize: 18,
  fontWeight: FontWeight.w600,
);
final _buttonShape = RoundedRectangleBorder(
  borderRadius: BorderRadius.circular(6),
);

/// A ring that shows where the keyboard focus is.
WidgetStateBorderSide _focusRing(Color color, {BorderSide? otherwise}) =>
    WidgetStateBorderSide.resolveWith(
      (states) => states.contains(WidgetState.focused)
          ? BorderSide(color: color, width: 3)
          : otherwise,
    );

final appTheme = ThemeData(
  fontFamily: AppFonts.family,
  colorScheme:
      ColorScheme.fromSeed(
        seedColor: AppColors.ink,
        surface: AppColors.page,
      ).copyWith(
        primary: AppColors.ink,
        onPrimary: Colors.white,
        onSurface: AppColors.ink,
        onSurfaceVariant: AppColors.inkSoft,
        outline: AppColors.outline,
        error: AppColors.higherRisk,
      ),
  scaffoldBackgroundColor: AppColors.page,
  appBarTheme: AppBarTheme(
    backgroundColor: AppColors.paper,
    foregroundColor: AppColors.ink,
    surfaceTintColor: Colors.transparent,
    scrolledUnderElevation: 0,
    centerTitle: false,
    systemOverlayStyle: systemBars,
    titleTextStyle: const TextStyle(
      fontFamily: AppFonts.family,
      color: AppColors.ink,
      fontSize: 19,
      fontWeight: FontWeight.w600,
    ),
  ),
  inputDecorationTheme: InputDecorationTheme(
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    helperStyle: AppText.note,
    suffixStyle: const TextStyle(color: AppColors.inkSoft, fontSize: 17),
    errorStyle: const TextStyle(color: AppColors.higherRisk, fontSize: 15),
    helperMaxLines: 3,
    errorMaxLines: 3,
    enabledBorder: _border(AppColors.outline),
    disabledBorder: _border(AppColors.outline.withAlpha(100)),
    focusedBorder: _border(AppColors.ink, 2),
    errorBorder: _border(AppColors.higherRisk),
    focusedErrorBorder: _border(AppColors.higherRisk, 2),
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      disabledBackgroundColor: AppColors.ink.withAlpha(200),
      disabledForegroundColor: Colors.white,
      minimumSize: const Size.fromHeight(56),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
      textStyle: _buttonText,
      shape: _buttonShape,
    ).copyWith(side: _focusRing(AppColors.gridMajor)),
  ),
  outlinedButtonTheme: OutlinedButtonThemeData(
    style:
        OutlinedButton.styleFrom(
          foregroundColor: AppColors.ink,
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          textStyle: _buttonText.copyWith(fontSize: 16),
          shape: _buttonShape,
        ).copyWith(
          side: _focusRing(
            AppColors.ink,
            otherwise: const BorderSide(color: AppColors.outline),
          ),
        ),
  ),
  textButtonTheme: TextButtonThemeData(
    style: TextButton.styleFrom(
      foregroundColor: AppColors.ink,
      minimumSize: const Size(48, 48),
      textStyle: _buttonText.copyWith(fontSize: 17),
      shape: _buttonShape,
    ).copyWith(side: _focusRing(AppColors.ink)),
  ),
  snackBarTheme: SnackBarThemeData(
    behavior: SnackBarBehavior.floating,
    backgroundColor: AppColors.ink,
    contentTextStyle: AppText.body.copyWith(
      fontFamily: AppFonts.family,
      color: Colors.white,
    ),
    actionTextColor: AppColors.gridMajor,
    shape: _buttonShape,
  ),
);
