import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/heart_field.dart';
import '../theme.dart';

/// A number that can be typed, or set by dragging the scale below it.
class NumberDial extends StatefulWidget {
  const NumberDial({
    super.key,
    required this.field,
    required this.controller,
    required this.onSubmitted,
    required this.leaving,
  });

  final HeartField field;
  final TextEditingController controller;
  final VoidCallback onSubmitted;

  /// Notifies when another question is about to be shown.
  final Listenable leaving;

  @override
  State<NumberDial> createState() => _NumberDialState();
}

class _NumberDialState extends State<NumberDial> {
  static const _gap = 11.0;

  late final ScrollController _scroll = ScrollController(
    initialScrollOffset: _offsetOf(_value ?? _start),
  );

  /// Set while the scale moves by itself. Every other movement, whether by
  /// finger, mouse wheel or momentum, sets the number.
  bool _isFollowing = false;

  /// Set while the scale changes the number, so as not to follow itself.
  bool _isSetting = false;

  /// Set once the question is left. It stays on screen for a moment, but must
  /// not change the answer any more.
  bool _isLeft = false;

  HeartField get _field => widget.field;
  int get _perUnit => _field.isDecimal ? 10 : 1;
  num? get _value => _field.parse(widget.controller.text);
  num get _start => ((_field.min + _field.max) / 2).round();
  double _offsetOf(num value) => (value - _field.min) * _perUnit * _gap;

  /// The nearest number on the scale, as text.
  String _format(num value) {
    final limited = value.clamp(_field.min, _field.max);
    return _field.isDecimal ? limited.toStringAsFixed(1) : '${limited.round()}';
  }

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onNumber);
    widget.leaving.addListener(_onLeaving);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onNumber);
    widget.leaving.removeListener(_onLeaving);
    _scroll.dispose();
    super.dispose();
  }

  void _onNumber() {
    setState(() {});
    if (!_isSetting) _follow();
  }

  void _onLeaving() {
    _isLeft = true;
    _follow();
  }

  /// Moves the scale to the number, which also ends any momentum.
  void _follow() {
    if (!_scroll.hasClients) return;
    final value = _value;
    _isFollowing = true;
    _scroll.jumpTo(value == null ? _scroll.offset : _offsetOf(value));
    _isFollowing = false;
  }

  void _set(num value) {
    final text = _format(value);
    if (_isLeft || text == widget.controller.text) return;
    HapticFeedback.selectionClick();
    _isSetting = true;
    widget.controller.text = text;
    _isSetting = false;
  }

  bool _onScroll(ScrollNotification notification) {
    if (notification is ScrollStartNotification &&
        notification.dragDetails != null) {
      _isFollowing = false;
      FocusScope.of(context).unfocus();
    } else if (_isFollowing || _isLeft) {
      return false;
    } else if (notification is ScrollUpdateNotification) {
      _set(_field.min + (_scroll.offset / _gap).round() / _perUnit);
    } else if (notification is ScrollEndNotification) {
      WidgetsBinding.instance
        ..addPostFrameCallback((_) => _rest())
        ..ensureVisualUpdate();
    }
    return false;
  }

  /// Comes to rest exactly on a mark.
  Future<void> _rest() async {
    final value = _value;
    if (!mounted || _isLeft || value == null) return;
    if (_scroll.position.isScrollingNotifier.value) return;
    _isFollowing = true;
    await _scroll.animateTo(
      _offsetOf(value),
      duration: const Duration(milliseconds: 120),
      curve: Curves.easeOut,
    );
    _isFollowing = false;
  }

  @override
  Widget build(BuildContext context) {
    final step = 1 / _perUnit;
    final value = _value;
    final up = num.parse(_format((value ?? _start) + step));
    final down = num.parse(_format((value ?? _start) - step));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final style = AppText.number.copyWith(
              fontSize: (constraints.maxWidth * 0.34).clamp(72, 116),
              color: AppColors.text,
            );
            return Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Flexible(
                  child: IntrinsicWidth(
                    child: Semantics(
                      label: '${_field.question} In ${_field.unit}.',
                      // Already very large.
                      child: MediaQuery.withNoTextScaling(
                        child: TextField(
                          key: ValueKey(_field.key),
                          controller: widget.controller,
                          style: style,
                          cursorColor: Mood.ember.core,
                          keyboardType: TextInputType.numberWithOptions(
                            decimal: _field.isDecimal,
                          ),
                          textInputAction: TextInputAction.next,
                          onSubmitted: (_) => widget.onSubmitted(),
                          inputFormatters: [
                            LengthLimitingTextInputFormatter(5),
                          ],
                          decoration: InputDecoration(
                            isCollapsed: true,
                            border: InputBorder.none,
                            hint: ExcludeSemantics(
                              child: Text(
                                '00',
                                style: style.copyWith(
                                  color: AppColors.text.withAlpha(115),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                MediaQuery.withClampedTextScaling(
                  maxScaleFactor: 1.4,
                  child: Text(
                    _field.unit!,
                    style: AppText.lead.copyWith(fontSize: 22),
                  ),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 20),
        Semantics(
          slider: true,
          label: '${_field.label}, scale',
          value: value == null ? 'Not set' : _field.describe(value),
          increasedValue: _field.describe(up),
          decreasedValue: _field.describe(down),
          onIncrease: () => _set(up),
          onDecrease: () => _set(down),
          child: ExcludeSemantics(
            child: SizedBox(
              height: 64,
              child: LayoutBuilder(
                builder: (context, constraints) => Stack(
                  children: [
                    NotificationListener<ScrollNotification>(
                      onNotification: _onScroll,
                      child: ScrollConfiguration(
                        behavior: const _DragWithAnything(),
                        child: SingleChildScrollView(
                          controller: _scroll,
                          scrollDirection: Axis.horizontal,
                          child: SizedBox(
                            width: _offsetOf(_field.max) + constraints.maxWidth,
                            height: 64,
                          ),
                        ),
                      ),
                    ),
                    Positioned.fill(
                      child: IgnorePointer(
                        child: CustomPaint(
                          painter: _ScalePainter(
                            _scroll,
                            marks: (_field.max - _field.min) * _perUnit,
                            first: _field.min * _perUnit,
                            isSet: value != null,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'From ${_field.min} to ${_field.max}. Drag the scale, or tap the '
          'number to type it.',
          style: AppText.note,
        ),
      ],
    );
  }
}

/// Lets a mouse drag the scale too, as on the web and on computers.
class _DragWithAnything extends MaterialScrollBehavior {
  const _DragWithAnything();

  @override
  Set<PointerDeviceKind> get dragDevices => PointerDeviceKind.values.toSet();

  @override
  Widget buildScrollbar(BuildContext _, Widget child, ScrollableDetails _) =>
      child;

  @override
  Widget buildOverscrollIndicator(
    BuildContext _,
    Widget child,
    ScrollableDetails _,
  ) => child;
}

class _ScalePainter extends CustomPainter {
  _ScalePainter(
    this.scroll, {
    required this.marks,
    required this.first,
    required this.isSet,
  }) : super(repaint: scroll);

  final ScrollController scroll;
  final int marks;
  final int first;
  final bool isSet;

  @override
  void paint(Canvas canvas, Size size) {
    const gap = _NumberDialState._gap;
    final offset = scroll.hasClients ? scroll.offset : 0.0;
    final middle = size.width / 2;
    final from = ((offset - middle) / gap).floor().clamp(0, marks);
    final to = ((offset + middle) / gap).ceil().clamp(0, marks);
    final paint = Paint()
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;

    for (var i = from; i <= to; i++) {
      final x = middle + i * gap - offset;
      final fade = 1 - ((x - middle).abs() / middle).clamp(0.0, 1.0);
      final isLong = (first + i) % 10 == 0;
      final isHalf = (first + i) % 5 == 0;
      final half = isLong
          ? 19.0
          : isHalf
          ? 13.0
          : 8.0;
      paint.color = AppColors.text.withValues(
        alpha: (isLong ? 0.95 : 0.6) * fade,
      );
      canvas.drawLine(
        Offset(x, size.height / 2 - half),
        Offset(x, size.height / 2 + half),
        paint,
      );
    }
    canvas.drawLine(
      Offset(middle, 4),
      Offset(middle, size.height - 4),
      Paint()
        ..color = isSet ? Mood.ember.core : AppColors.outline
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_ScalePainter oldDelegate) => oldDelegate.isSet != isSet;
}
