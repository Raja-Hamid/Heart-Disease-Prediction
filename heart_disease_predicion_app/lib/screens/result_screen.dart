import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../models/heart_field.dart';
import '../models/prediction_result.dart';
import '../theme.dart';
import '../widgets/disclaimer.dart';
import '../widgets/page_scaffold.dart';

class ResultScreen extends StatelessWidget {
  const ResultScreen({super.key, required this.result, this.input = const {}});

  final PredictionResult result;

  /// The values the result is based on, by field key.
  final Map<String, num> input;

  @override
  Widget build(BuildContext context) {
    return PageScaffold(
      title: 'Your estimate',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Verdict(result: result),
          const SizedBox(height: 28),
          _Comparison(result: result),
          const SizedBox(height: 28),
          if (input.isNotEmpty) ...[
            _Answers(input: input),
            const SizedBox(height: 20),
          ],
          const Disclaimer(),
          const SizedBox(height: 28),
          FilledButton(
            onPressed: () => Get.back<void>(),
            child: const Text('Change my answers'),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () => Get.until((route) => route.isFirst),
            child: const Text('Start over'),
          ),
        ],
      ),
    );
  }
}

class _Verdict extends StatelessWidget {
  const _Verdict({required this.result});

  final PredictionResult result;

  @override
  Widget build(BuildContext context) {
    final (icon, color, title, detail) = switch (result) {
      PredictionResult(modelsAgree: false) => (
        Icons.help_outline,
        AppColors.inconclusive,
        'Inconclusive',
        'The two models disagree, and neither is clearly the more accurate, '
            'so treat this result with care.',
      ),
      PredictionResult(logistic: ModelResult(hasDisease: true)) => (
        Icons.warning_amber_rounded,
        AppColors.higherRisk,
        'Higher risk',
        'Both models found a pattern linked to heart disease.',
      ),
      _ => (
        Icons.check_circle_outline,
        AppColors.lowerRisk,
        'Lower risk',
        'Neither model found a pattern linked to heart disease. '
            'This does not rule it out.',
      ),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Lines the drawing up with the text; the icon has a margin of its own.
        Transform.translate(
          offset: const Offset(-4, 0),
          child: Icon(icon, color: color, size: 44),
        ),
        const SizedBox(height: 8),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Semantics(
            header: true,
            child: Text(title, style: AppText.display.copyWith(color: color)),
          ),
        ),
        const SizedBox(height: 10),
        Text(detail, style: AppText.lead),
      ],
    );
  }
}

/// Both models on one scale, so that agreement is visible at a glance.
class _Comparison extends StatelessWidget {
  const _Comparison({required this.result});

  final PredictionResult result;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(border: Border.all(color: AppColors.gridMajor)),
      child: ColoredBox(
        color: AppColors.paper,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: const Text(
                  'Estimated chance of heart disease',
                  style: AppText.label,
                ),
              ),
              const SizedBox(height: 18),
              _ModelRow(name: 'Logistic regression', model: result.logistic),
              const SizedBox(height: 22),
              _ModelRow(name: 'Neural network', model: result.ann),
              const SizedBox(height: 18),
              const Text(
                'From the middle line (50%) up, a model says higher risk.',
                style: AppText.note,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ModelRow extends StatelessWidget {
  const _ModelRow({required this.name, required this.model});

  final String name;
  final ModelResult model;

  /// The models are never fully certain, so 0% and 100% are not shown.
  String get _probability {
    final percent = (model.probability * 100).round();
    if (percent < 1) return 'under 1%';
    if (percent > 99) return 'over 99%';
    return '$percent%';
  }

  @override
  Widget build(BuildContext context) {
    final color = model.hasDisease ? AppColors.higherRisk : AppColors.lowerRisk;
    final still = MediaQuery.disableAnimationsOf(context);

    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.end,
            spacing: 12,
            children: [
              Text(name, style: AppText.body),
              Text(_probability, style: AppText.section.copyWith(color: color)),
            ],
          ),
          const SizedBox(height: 6),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: model.probability.clamp(0.01, 1)),
            duration: Duration(milliseconds: still ? 0 : 900),
            curve: Curves.easeOutCubic,
            builder: (_, value, _) => CustomPaint(
              size: const Size.fromHeight(26),
              painter: _ScalePainter(value, color),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${model.hasDisease ? 'Higher risk' : 'Lower risk'}. '
            'This model was right for about '
            '${(model.accuracy * 100).round()} in 100 people in testing.',
            style: AppText.note,
          ),
        ],
      ),
    );
  }
}

class _ScalePainter extends CustomPainter {
  const _ScalePainter(this.value, this.color);

  final double value;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final track = Rect.fromLTWH(0, 6, size.width, size.height - 12);
    canvas.drawRect(track, Paint()..color = AppColors.page);
    final grid = Paint()..color = AppColors.gridMajor;
    for (var i = 0; i <= 10; i++) {
      final x = size.width * i / 10;
      canvas.drawLine(Offset(x, track.top), Offset(x, track.bottom), grid);
    }
    canvas.drawRect(
      Rect.fromLTWH(0, track.top, size.width * value, track.height),
      Paint()..color = color,
    );
    // The 50% mark, outlined in white to stay visible on the bar.
    final middle = size.width / 2;
    for (final (paint, width) in [
      (AppColors.page, 5.0),
      (AppColors.ink, 2.0),
    ]) {
      canvas.drawLine(
        Offset(middle, 0),
        Offset(middle, size.height),
        Paint()
          ..color = paint
          ..strokeWidth = width,
      );
    }
  }

  @override
  bool shouldRepaint(_ScalePainter oldDelegate) =>
      oldDelegate.value != value || oldDelegate.color != color;
}

class _Answers extends StatelessWidget {
  const _Answers({required this.input});

  final Map<String, num> input;

  @override
  Widget build(BuildContext context) {
    const line = Border(
      top: BorderSide(color: AppColors.gridMajor),
      bottom: BorderSide(color: AppColors.gridMajor),
    );
    return ExpansionTile(
      title: const Text('What you entered', style: AppText.label),
      shape: line,
      collapsedShape: line,
      tilePadding: EdgeInsets.zero,
      childrenPadding: const EdgeInsets.only(bottom: 12),
      children: [
        for (final field in heartFields)
          if (input[field.key] case final value?)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 16,
                children: [
                  Expanded(child: Text(field.label, style: AppText.note)),
                  Expanded(
                    child: Text(field.describe(value), style: AppText.body),
                  ),
                ],
              ),
            ),
      ],
    );
  }
}
