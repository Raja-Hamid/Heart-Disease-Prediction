import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/heart_field.dart';
import '../theme.dart';

/// The answers to a question, of which one can be chosen.
class OptionCards extends StatelessWidget {
  const OptionCards({
    super.key,
    required this.field,
    required this.value,
    required this.onChanged,
  });

  final HeartField field;
  final int? value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: field.question,
      child: Column(
        spacing: 12,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final MapEntry(key: code, value: text) in field.options!.entries)
            _Card(
              text: text,
              detail: field.details[code],
              slope: field.key == 'slope' ? code : null,
              selected: value == code,
              onTap: () {
                HapticFeedback.selectionClick();
                onChanged(code);
              },
            ),
        ],
      ),
    );
  }
}

class _Card extends StatefulWidget {
  const _Card({
    required this.text,
    required this.detail,
    required this.slope,
    required this.selected,
    required this.onTap,
  });

  final String text;
  final String? detail;
  final int? slope;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_Card> createState() => _CardState();
}

class _CardState extends State<_Card> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final _Card(:text, :detail, :slope, :selected, :onTap) = widget;
    final radius = BorderRadius.circular(24);

    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        decoration: BoxDecoration(
          borderRadius: radius,
          color: selected ? const Color(0x47FF8A64) : AppColors.surface,
          border: Border.all(
            width: _focused ? 3 : 2,
            color: _focused
                ? Colors.white
                : selected
                ? Mood.ember.glow
                : AppColors.outline,
          ),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: radius,
            // The edge shows the focus.
            focusColor: Colors.transparent,
            onTap: onTap,
            onFocusChange: (focused) => setState(() => _focused = focused),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 60),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 13,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // The drawing goes below when the text is large.
                          Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 12,
                            children: [
                              // Keeps the longest word on one line.
                              MediaQuery.withClampedTextScaling(
                                maxScaleFactor: 1.5,
                                child: Text(text, style: AppText.label),
                              ),
                              if (slope case final code?)
                                CustomPaint(
                                  size: const Size(66, 36),
                                  painter: _SlopePainter(code),
                                ),
                            ],
                          ),
                          if (detail case final detail?)
                            Text(detail, style: AppText.note),
                        ],
                      ),
                    ),
                    if (selected)
                      Padding(
                        padding: const EdgeInsets.only(left: 12),
                        child: Icon(
                          Icons.check_circle,
                          color: Mood.ember.glow,
                          size: 26,
                        ),
                      )
                    else if (slope != null)
                      // Keeps the drawings in place.
                      const SizedBox(width: 38),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// How the part after the spike looks for each `slope` code in heart.csv.
class _SlopePainter extends CustomPainter {
  const _SlopePainter(this.code);

  final int code;

  @override
  void paint(Canvas canvas, Size size) {
    final (start, end) = switch (code) {
      0 => (0.92, 0.6), // up
      1 => (0.8, 0.8), // flat
      _ => (0.68, 0.98), // down
    };
    Offset at(double x, double y) => Offset(x * size.width, y * size.height);
    void line(List<Offset> points, double width, Color color) =>
        canvas.drawPath(
          Path()..addPolygon(points, false),
          Paint()
            ..color = color
            ..style = PaintingStyle.stroke
            ..strokeWidth = width
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round,
        );

    final segment = [at(0.36, start), at(0.7, end)];
    line(
      [at(0, 0.5), at(0.2, 0.5), at(0.28, 0.02), segment.first],
      1.6,
      AppColors.textSoft,
    );
    line([segment.last, at(0.8, 0.5), at(1, 0.5)], 1.6, AppColors.textSoft);
    line(segment, 4.5, Mood.ember.glow);
  }

  @override
  bool shouldRepaint(_SlopePainter oldDelegate) => oldDelegate.code != code;
}
