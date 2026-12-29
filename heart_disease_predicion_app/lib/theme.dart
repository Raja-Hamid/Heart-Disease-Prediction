import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// The colours of one state of the app: its light and the dark around it.
class Mood {
  const Mood({
    required this.core,
    required this.glow,
    required this.near,
    required this.mid,
    required this.far,
  });

  /// The two colours of the heart.
  final Color core;
  final Color glow;

  /// The background, from behind the heart to the edges.
  final Color near;
  final Color mid;
  final Color far;

  static const ember = Mood(
    core: Color(0xFFFF5A4F),
    glow: Color(0xFFFFC07A),
    near: Color(0xFF5A1540),
    mid: Color(0xFF2C0B2A),
    far: Color(0xFF170818),
  );
  static const higherRisk = Mood(
    core: Color(0xFFFF2747),
    glow: Color(0xFFFF9DA6),
    near: Color(0xFF6E0B20),
    mid: Color(0xFF310716),
    far: Color(0xFF16050C),
  );
  static const lowerRisk = Mood(
    core: Color(0xFF1FD6B0),
    glow: Color(0xFFB8FFD9),
    near: Color(0xFF0F5A5C),
    mid: Color(0xFF0C2B3A),
    far: Color(0xFF0A1322),
  );
  static const inconclusive = Mood(
    core: Color(0xFFFFA31F),
    glow: Color(0xFFFFF0B0),
    near: Color(0xFF5C3D0C),
    mid: Color(0xFF2B1C10),
    far: Color(0xFF140D0C),
  );

  static Mood lerp(Mood a, Mood b, double t) => Mood(
    core: Color.lerp(a.core, b.core, t)!,
    glow: Color.lerp(a.glow, b.glow, t)!,
    near: Color.lerp(a.near, b.near, t)!,
    mid: Color.lerp(a.mid, b.mid, t)!,
    far: Color.lerp(a.far, b.far, t)!,
  );
}

/// Whether the person has asked their device for less movement. iOS reports
/// this separately from the other platforms.
bool prefersStillness(BuildContext context) =>
    MediaQuery.disableAnimationsOf(context) ||
    MediaQuery.reduceMotionOf(context);

class AppColors {
  static const text = Color(0xFFFFF2EC);
  static const textSoft = Color(0xCCFFF2EC);
  static const onLight = Color(0xFF35091F);
  static const surface = Color(0x14FFFFFF);
  static const outline = Color(0x73FFFFFF);
  static const error = Color(0xFFFFB3A6);
  static const sheet = Color(0xFF33112F);
}

class AppText {
  static const _display = 'Bricolage Display';

  static const headline = TextStyle(
    fontFamily: _display,
    fontSize: 50,
    height: 1,
    letterSpacing: -1.6,
    fontWeight: FontWeight.w600,
  );
  static const question = TextStyle(
    fontFamily: _display,
    fontSize: 32,
    height: 1.1,
    letterSpacing: -0.7,
    fontWeight: FontWeight.w600,
  );
  static const number = TextStyle(
    fontFamily: _display,
    fontSize: 116,
    height: 1,
    letterSpacing: -5,
    fontWeight: FontWeight.w300,
  );
  static const percent = TextStyle(
    fontFamily: _display,
    fontSize: 32,
    height: 1.1,
    letterSpacing: -0.7,
    fontWeight: FontWeight.w600,
  );
  static const lead = TextStyle(
    fontSize: 18,
    height: 1.45,
    color: AppColors.textSoft,
  );
  static const label = TextStyle(
    fontSize: 18,
    height: 1.3,
    fontWeight: FontWeight.w600,
  );
  static const note = TextStyle(
    fontSize: 15.5,
    height: 1.4,
    color: AppColors.textSoft,
  );
}

/// Light icons on the app's own background.
const systemBars = SystemUiOverlayStyle(
  statusBarColor: Colors.transparent,
  statusBarIconBrightness: Brightness.light,
  statusBarBrightness: Brightness.dark,
  systemNavigationBarColor: Colors.transparent,
  systemNavigationBarIconBrightness: Brightness.light,
  systemNavigationBarContrastEnforced: false,
);

const _buttonText = TextStyle(
  fontFamily: 'Bricolage Text',
  fontSize: 19,
  fontWeight: FontWeight.w600,
);

/// A ring that shows where the keyboard focus is.
WidgetStateBorderSide _focusRing({BorderSide? otherwise}) =>
    WidgetStateBorderSide.resolveWith(
      (states) => states.contains(WidgetState.focused)
          ? const BorderSide(color: Colors.white, width: 3)
          : otherwise,
    );

final appTheme = ThemeData(
  brightness: Brightness.dark,
  fontFamily: 'Bricolage Text',
  colorScheme:
      ColorScheme.fromSeed(
        seedColor: Mood.ember.core,
        brightness: Brightness.dark,
      ).copyWith(
        primary: Mood.ember.glow,
        onSurface: AppColors.text,
        error: AppColors.error,
      ),
  scaffoldBackgroundColor: Mood.ember.far,
  // For rows, which have no edge to draw a ring on.
  focusColor: const Color(0x59FFFFFF),
  iconButtonTheme: IconButtonThemeData(style: ButtonStyle(side: _focusRing())),
  outlinedButtonTheme: OutlinedButtonThemeData(
    style:
        OutlinedButton.styleFrom(
          foregroundColor: AppColors.text,
          backgroundColor: AppColors.surface,
          minimumSize: const Size.fromHeight(60),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          textStyle: _buttonText,
          shape: const StadiumBorder(),
        ).copyWith(
          side: _focusRing(
            otherwise: const BorderSide(color: AppColors.outline),
          ),
        ),
  ),
  textButtonTheme: TextButtonThemeData(
    style: TextButton.styleFrom(
      foregroundColor: AppColors.text,
      minimumSize: const Size(48, 48),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      textStyle: _buttonText.copyWith(fontSize: 17),
      shape: const StadiumBorder(),
    ).copyWith(side: _focusRing()),
  ),
  bottomSheetTheme: const BottomSheetThemeData(
    backgroundColor: AppColors.sheet,
    showDragHandle: true,
  ),
  snackBarTheme: SnackBarThemeData(
    behavior: SnackBarBehavior.floating,
    backgroundColor: AppColors.text,
    contentTextStyle: const TextStyle(
      fontFamily: 'Bricolage Text',
      fontSize: 16,
      height: 1.35,
      color: AppColors.onLight,
    ),
    actionTextColor: const Color(0xFFA3173A),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
  ),
);
