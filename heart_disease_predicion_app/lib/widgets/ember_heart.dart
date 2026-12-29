import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' show PointMode;

import 'package:flutter/material.dart';

import '../theme.dart';

/// Points on and just inside a 3D heart, as x, depth and height. Upright, about
/// 2.3 wide and centred near zero. Made once, always the same.
final Float32List _points = () {
  bool inside(double x, double y, double z) {
    final a = x * x + 2.25 * y * y + z * z - 1;
    return a * a * a - x * x * z * z * z - 0.1125 * y * y * z * z * z < 0;
  }

  final random = Random(7);
  final points = Float32List(_count * 3);
  for (var i = 0; i < _count; i++) {
    // A random direction, followed outwards to the surface.
    final turn = random.nextDouble() * 2 * pi;
    final z = 2 * random.nextDouble() - 1;
    final flat = sqrt(1 - z * z);
    final (x, y) = (flat * cos(turn), flat * sin(turn));
    var (low, high) = (0.0, 1.6);
    for (var step = 0; step < 16; step++) {
      final middle = (low + high) / 2;
      if (inside(x * middle, y * middle, z * middle)) {
        low = middle;
      } else {
        high = middle;
      }
    }
    final reach =
        low *
        (random.nextDouble() < 0.8 ? 1 : 0.55 + 0.45 * random.nextDouble());
    points[i * 3] = x * reach;
    points[i * 3 + 1] = y * reach;
    points[i * 3 + 2] = z * reach;
  }
  return points;
}();
const _count = 5200;

/// A heart made of light. It turns slowly and beats softly, unless the person
/// has asked their device for less motion.
class EmberHeart extends StatefulWidget {
  const EmberHeart({super.key, this.mood = Mood.ember, this.fill = 1});

  final Mood mood;

  /// How much of the heart is lit, from the bottom up.
  final double fill;

  @override
  State<EmberHeart> createState() => _EmberHeartState();
}

class _EmberHeartState extends State<EmberHeart>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 14),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (prefersStillness(context)) {
      _controller
        ..stop()
        ..value = 0.06;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = prefersStillness(context);
    return ExcludeSemantics(
      child: RepaintBoundary(
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: widget.fill),
          duration: Duration(milliseconds: still ? 0 : 700),
          curve: Curves.easeOutCubic,
          builder: (_, fill, _) => CustomPaint(
            size: Size.infinite,
            painter: _HeartPainter(_controller, widget.mood, fill),
          ),
        ),
      ),
    );
  }
}

class _HeartPainter extends CustomPainter {
  _HeartPainter(this.time, this.mood, this.fill) : super(repaint: time);

  final Animation<double> time;
  final Mood mood;
  final double fill;

  static const _depths = 6;

  // Points are drawn in groups that share a colour, brightness and size.
  static final _groups = List.generate(
    _depths * 4,
    (_) => Float32List(_count * 2),
  );
  static final _lengths = List.filled(_depths * 4, 0);

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    double bump(double x, double at) => exp(-pow((x - at) / 0.07, 2));
    final beat = time.value * 12 % 1;
    final scale =
        min(size.width / 2.6, size.height / 2.45) *
        (1 + 0.022 * (bump(beat, 0.15) + 0.6 * bump(beat, 0.38)));
    final centre = size.center(Offset(0, scale * 0.1));

    canvas.drawCircle(
      centre,
      scale * 1.9,
      Paint()
        ..shader = RadialGradient(
          colors: [
            mood.core.withValues(alpha: 0.12 + 0.3 * fill),
            mood.core.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: centre, radius: scale * 1.9)),
    );

    // It swings to and fro, because a heart seen from the side is not a heart.
    final turn = 0.5 * sin(time.value * 2 * pi);
    final (sine, cosine) = (sin(turn), cos(turn));
    final level = -1.05 + 2.35 * fill;
    final count = (_count * (scale / 140).clamp(0.3, 1)).round();

    _lengths.fillRange(0, _lengths.length, 0);
    for (var i = 0; i < count; i++) {
      final x = _points[i * 3];
      final y = _points[i * 3 + 1];
      final z = _points[i * 3 + 2];
      final across = x * cosine - y * sine;
      final away = x * sine + y * cosine;
      final depth = ((away + 0.75) / 1.5 * _depths).floor().clamp(
        0,
        _depths - 1,
      );
      final isGlow = z * 0.6 + across * 0.5 + 0.1 * sin(x * 40) > 0.12;
      final isLit = z <= level;
      final group = depth * 4 + (isGlow ? 2 : 0) + (isLit ? 1 : 0);
      final near = scale * (1 - away * 0.14);
      final at = _lengths[group];
      _groups[group][at] = centre.dx + across * near;
      _groups[group][at + 1] = centre.dy - z * near;
      _lengths[group] = at + 2;
    }

    final dot = sqrt((scale / 140).clamp(0.3, 1.6));
    for (var group = _groups.length - 1; group >= 0; group--) {
      if (_lengths[group] == 0) continue;
      final near = 1 - (group ~/ 4) / (_depths - 1);
      final color = group & 2 != 0 ? mood.glow : mood.core;
      final light = 0.14 + 0.8 * pow(near, 1.4);
      canvas.drawRawPoints(
        PointMode.points,
        Float32List.sublistView(_groups[group], 0, _lengths[group]),
        Paint()
          ..color = color.withValues(alpha: group & 1 != 0 ? light : light / 6)
          ..strokeWidth = (1.4 + 2.4 * near) * dot
          ..strokeCap = StrokeCap.round
          ..blendMode = BlendMode.plus,
      );
    }
  }

  @override
  bool shouldRepaint(_HeartPainter oldDelegate) =>
      oldDelegate.mood != mood || oldDelegate.fill != fill;
}
