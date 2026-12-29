import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme.dart';

/// The glowing background of every screen.
class EmberPage extends StatelessWidget {
  const EmberPage({super.key, this.mood = Mood.ember, required this.child});

  /// Keeps lines readable on wide screens.
  static const maxWidth = 520.0;

  final Mood mood;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: systemBars,
      child: Scaffold(
        body: DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: const Alignment(0, -0.45),
              radius: 1.35,
              colors: [mood.near, mood.mid, mood.far],
              stops: const [0, 0.5, 1],
            ),
          ),
          child: SizedBox.expand(child: child),
        ),
      ),
    );
  }
}

/// Centres a column of content and gives it the page margins.
class PageColumn extends StatelessWidget {
  const PageColumn({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Center(
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: EmberPage.maxWidth),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: SizedBox(width: double.infinity, child: child),
        ),
      ),
    );
  }
}

/// A large title. It grows less than other text, because it is large already,
/// and shrinks when a word would not fit.
class BigTitle extends StatelessWidget {
  const BigTitle(this.text, {super.key, this.style = AppText.headline});

  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.25,
      child: LayoutBuilder(
        builder: (context, constraints) {
          var fitted = style;
          final longest = text
              .split(' ')
              .reduce((a, b) => a.length >= b.length ? a : b);
          final painter = TextPainter(
            text: TextSpan(
              text: longest,
              style: DefaultTextStyle.of(context).style.merge(style),
            ),
            textDirection: TextDirection.ltr,
            textScaler: MediaQuery.textScalerOf(context),
          )..layout();
          if (painter.width > constraints.maxWidth) {
            fitted = style.copyWith(
              fontSize:
                  style.fontSize! * constraints.maxWidth / painter.width * 0.98,
            );
          }
          painter.dispose();
          return Semantics(header: true, child: Text(text, style: fitted));
        },
      ),
    );
  }
}

/// The one button that moves things forward.
class EmberButton extends StatefulWidget {
  const EmberButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;

  @override
  State<EmberButton> createState() => _EmberButtonState();
}

class _EmberButtonState extends State<EmberButton> {
  bool _focused = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(40);
    return Semantics(
      button: true,
      enabled: widget.onPressed != null,
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1,
        duration: const Duration(milliseconds: 120),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: radius,
            gradient: const LinearGradient(
              colors: [Color(0xFFFF6B57), Color(0xFFFFB06B)],
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x59FF6B57),
                blurRadius: 28,
                offset: Offset(0, 10),
              ),
            ],
            border: _focused
                ? Border.all(
                    color: Colors.white,
                    width: 3,
                    strokeAlign: BorderSide.strokeAlignOutside,
                  )
                : null,
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              borderRadius: radius,
              onTap: widget.onPressed,
              onFocusChange: (focused) => setState(() => _focused = focused),
              onHighlightChanged: (down) => setState(() => _pressed = down),
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: 62,
                  minWidth: double.infinity,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 12,
                  ),
                  child: Center(
                    heightFactor: 1,
                    child: widget.isLoading
                        ? const SizedBox.square(
                            dimension: 26,
                            child: CircularProgressIndicator(
                              color: AppColors.onLight,
                              strokeWidth: 3,
                              semanticsLabel: 'Getting your estimate',
                            ),
                          )
                        : Text(
                            widget.label,
                            textAlign: TextAlign.center,
                            style: AppText.label.copyWith(
                              fontSize: 20,
                              color: AppColors.onLight,
                            ),
                          ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
