import 'dart:math';

import 'package:flutter/material.dart';

import '../theme.dart';

/// Height of a heartbeat at [t], from 0 at its start to 1 at its end. The
/// tallest peak is 1. This is a drawing, not anyone's measurement.
double _beat(double t) {
  double wave(double height, double centre, double width) =>
      height * exp(-pow((t - centre) / width, 2));
  return wave(0.13, 0.22, 0.045) + // P
      wave(-0.12, 0.36, 0.016) + // Q
      wave(1, 0.41, 0.022) + // R
      wave(-0.3, 0.46, 0.02) + // S
      wave(0.26, 0.7, 0.065); // T
}

/// The grid of ECG paper: small squares, with every fifth line heavier.
class EcgPaper extends StatelessWidget {
  const EcgPaper({super.key, this.child});

  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: CustomPaint(painter: const _PaperPainter(), child: child),
    );
  }
}

class _PaperPainter extends CustomPainter {
  const _PaperPainter();

  static const _square = 7.0;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = AppColors.paper);
    final minor = Paint()..color = AppColors.gridMinor;
    final major = Paint()..color = AppColors.gridMajor;
    // Heavy lines last, so that the light ones do not cross over them.
    for (final heavy in [false, true]) {
      final paint = heavy ? major : minor;
      for (var i = 0; i * _square <= size.width; i++) {
        if ((i % 5 == 0) != heavy) continue;
        canvas.drawLine(
          Offset(i * _square, 0),
          Offset(i * _square, size.height),
          paint,
        );
      }
      for (var i = 0; i * _square <= size.height; i++) {
        if ((i % 5 == 0) != heavy) continue;
        canvas.drawLine(
          Offset(0, i * _square),
          Offset(size.width, i * _square),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_PaperPainter oldDelegate) => false;
}

/// A trace that is drawn once, from left to right.
class EcgTrace extends StatefulWidget {
  const EcgTrace({super.key});

  @override
  State<EcgTrace> createState() => _EcgTraceState();
}

class _EcgTraceState extends State<EcgTrace>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller.isAnimating || _controller.isCompleted) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
    } else {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CustomPaint(painter: _TracePainter(_controller));
  }
}

class _TracePainter extends CustomPainter {
  _TracePainter(this.progress) : super(repaint: progress);

  final Animation<double> progress;

  @override
  void paint(Canvas canvas, Size size) {
    const beatWidth = 150.0;
    final baseline = size.height * 0.66;
    final height = min(size.height * 0.46, 170);
    double y(double x) => baseline - height * _beat((x / beatWidth) % 1);

    final end = size.width * progress.value;
    final path = Path()..moveTo(0, y(0));
    for (var x = 0.5; x <= end; x += 0.5) {
      path.lineTo(x, y(x));
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = AppColors.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeJoin = StrokeJoin.round,
    );
    if (!progress.isCompleted) {
      canvas.drawCircle(Offset(end, y(end)), 6, Paint()..color = AppColors.ink);
    }
  }

  @override
  bool shouldRepaint(_TracePainter oldDelegate) => false;
}

/// Progress through the form: one heartbeat for each answer, in the order of
/// the questions. A question that is still open is a flat line.
class EcgProgress extends StatelessWidget {
  const EcgProgress({super.key, required this.answered});

  final List<bool> answered;

  @override
  Widget build(BuildContext context) {
    final count = answered.where((done) => done).length;
    final total = answered.length;
    final still = MediaQuery.disableAnimationsOf(context);

    return DecoratedBox(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.gridMajor)),
      ),
      child: EcgPaper(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 44,
                child: Row(
                  children: [
                    for (final done in answered)
                      Expanded(
                        child: TweenAnimationBuilder<double>(
                          tween: Tween(end: done ? 1 : 0),
                          duration: Duration(milliseconds: still ? 0 : 350),
                          curve: Curves.easeOutBack,
                          builder: (_, value, _) => CustomPaint(
                            size: Size.infinite,
                            painter: _BeatPainter(value),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 4),
              Text(
                count == total
                    ? 'All $total results entered'
                    : '$count of $total results entered',
                style: AppText.note.copyWith(color: AppColors.ink),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BeatPainter extends CustomPainter {
  const _BeatPainter(this.strength);

  final double strength;

  @override
  void paint(Canvas canvas, Size size) {
    final baseline = size.height * 0.72;
    final height = size.height * 0.62 * strength;
    final path = Path()..moveTo(0, baseline);
    for (var x = 0.25; x <= size.width; x += 0.25) {
      path.lineTo(x, baseline - height * _beat(x / size.width));
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = Color.lerp(
          AppColors.outline,
          AppColors.ink,
          strength.clamp(0, 1),
        )!
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_BeatPainter oldDelegate) =>
      oldDelegate.strength != strength;
}

/// How the part after the spike looks for each `slope` code in heart.csv.
class SlopeGlyph extends StatelessWidget {
  const SlopeGlyph({super.key, required this.code, required this.color});

  final int code;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size(60, 34),
      painter: _SlopePainter(code, color),
    );
  }
}

class _SlopePainter extends CustomPainter {
  const _SlopePainter(this.code, this.color);

  final int code;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final (start, end) = switch (code) {
      0 => (0.92, 0.6), // up
      1 => (0.8, 0.8), // flat
      _ => (0.68, 0.98), // down
    };
    Offset at(double x, double y) => Offset(x * size.width, y * size.height);
    void line(List<Offset> points, double width) => canvas.drawPath(
      Path()..addPolygon(points, false),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    final segment = [at(0.36, start), at(0.7, end)];
    line([at(0, 0.5), at(0.2, 0.5), at(0.28, 0.02), segment.first], 1.5);
    line(segment, 3.5);
    line([segment.last, at(0.8, 0.5), at(1, 0.5)], 1.5);
  }

  @override
  bool shouldRepaint(_SlopePainter oldDelegate) =>
      oldDelegate.code != code || oldDelegate.color != color;
}
