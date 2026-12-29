import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../models/heart_field.dart';
import '../models/prediction_result.dart';
import '../theme.dart';
import '../widgets/disclaimer.dart';
import '../widgets/ember_heart.dart';
import '../widgets/ember_page.dart';

class ResultScreen extends StatelessWidget {
  const ResultScreen({super.key, required this.result, this.input = const {}});

  final PredictionResult result;

  /// The values the result is based on, by field key.
  final Map<String, num> input;

  @override
  Widget build(BuildContext context) {
    final (target, icon, title, detail) = switch (result) {
      PredictionResult(modelsAgree: false) => (
        Mood.inconclusive,
        Icons.help_outline_rounded,
        'Inconclusive',
        'The two models disagree, and neither is clearly the more accurate, '
            'so treat this result with care.',
      ),
      PredictionResult(logistic: ModelResult(hasDisease: true)) => (
        Mood.higherRisk,
        Icons.warning_amber_rounded,
        'Higher risk',
        'Both models found a pattern linked to heart disease.',
      ),
      _ => (
        Mood.lowerRisk,
        Icons.check_circle_outline_rounded,
        'Lower risk',
        'Neither model found a pattern linked to heart disease. '
            'This does not rule it out.',
      ),
    };
    final still = prefersStillness(context);
    final height = MediaQuery.sizeOf(context).height;

    // The heart arrives in the colours of the questions and then turns.
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: still ? 0 : 1400),
      curve: Curves.easeInOutCubic,
      builder: (context, progress, content) {
        final mood = Mood.lerp(Mood.ember, target, progress);
        return EmberPage(
          mood: mood,
          child: SingleChildScrollView(
            // Not a SafeArea, which would cut off the glow.
            padding: MediaQuery.paddingOf(context),
            child: Column(
              children: [
                SizedBox(
                  height: (height * 0.36).clamp(150, 340),
                  child: EmberHeart(mood: mood),
                ),
                content!,
              ],
            ),
          ),
        );
      },
      child: PageColumn(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              spacing: 12,
              children: [
                Icon(icon, color: target.glow, size: 38),
                Expanded(child: BigTitle(title)),
              ],
            ),
            const SizedBox(height: 12),
            Text(detail, style: AppText.lead),
            const SizedBox(height: 26),
            Semantics(
              header: true,
              child: const Text(
                'Estimated chance of heart disease',
                style: AppText.label,
              ),
            ),
            const SizedBox(height: 12),
            _ModelCard(
              name: 'Logistic regression',
              model: result.logistic,
              mood: target,
            ),
            const SizedBox(height: 12),
            _ModelCard(name: 'Neural network', model: result.ann, mood: target),
            const SizedBox(height: 12),
            const Text(
              'From the middle mark (50%) up, a model says higher risk.',
              style: AppText.note,
            ),
            const SizedBox(height: 14),
            if (input.isNotEmpty) _Answers(input: input),
            const SizedBox(height: 14),
            const Disclaimer(),
            const SizedBox(height: 24),
            OutlinedButton(
              onPressed: () => Get.back<void>(),
              child: const Text('Change my answers'),
            ),
            const SizedBox(height: 6),
            TextButton(
              onPressed: () => Get.until((route) => route.isFirst),
              child: const Text('Start over'),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}

class _ModelCard extends StatelessWidget {
  const _ModelCard({
    required this.name,
    required this.model,
    required this.mood,
  });

  final String name;
  final ModelResult model;
  final Mood mood;

  /// The models are never fully certain, so 0% and 100% are not shown.
  String get _probability {
    final percent = (model.probability * 100).round();
    if (percent < 1) return 'under 1%';
    if (percent > 99) return 'over 99%';
    // Rounding must not lift it to the mark that means higher risk.
    if (percent == 50 && !model.hasDisease) return 'under 50%';
    return '$percent%';
  }

  @override
  Widget build(BuildContext context) {
    final still = prefersStillness(context);

    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(28),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              children: [
                Text(name, style: AppText.label),
                Text(_probability, style: AppText.percent),
              ],
            ),
            const SizedBox(height: 10),
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: model.probability.clamp(0, 1)),
              duration: Duration(milliseconds: still ? 0 : 1400),
              curve: Curves.easeInOutCubic,
              builder: (_, value, _) => CustomPaint(
                size: const Size.fromHeight(20),
                painter: _BarPainter(value, mood),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              '${model.hasDisease ? 'Higher risk' : 'Lower risk'}. '
              'Right for about ${(model.accuracy * 100).round()} in 100 people '
              'in testing.',
              style: AppText.note,
            ),
          ],
        ),
      ),
    );
  }
}

class _BarPainter extends CustomPainter {
  const _BarPainter(this.value, this.mood);

  final double value;
  final Mood mood;

  @override
  void paint(Canvas canvas, Size size) {
    final track = Rect.fromLTWH(0, 5, size.width, 10);
    const round = Radius.circular(5);
    canvas.drawRRect(
      RRect.fromRectAndRadius(track, round),
      Paint()..color = Colors.white.withAlpha(38),
    );
    final bar = Rect.fromLTWH(
      0,
      track.top,
      (size.width * value).clamp(10, size.width),
      track.height,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(bar, round),
      Paint()
        ..shader = LinearGradient(
          colors: [mood.core, mood.glow],
        ).createShader(track),
    );
    // The 50% mark, with a dark edge to stay visible on the bar.
    final middle = Offset(size.width / 2, 0);
    for (final (color, width) in [(mood.far, 6.0), (AppColors.text, 2.5)]) {
      canvas.drawLine(
        middle,
        middle.translate(0, size.height),
        Paint()
          ..color = color
          ..strokeWidth = width,
      );
    }
  }

  @override
  bool shouldRepaint(_BarPainter oldDelegate) =>
      oldDelegate.value != value || oldDelegate.mood != mood;
}

class _Answers extends StatelessWidget {
  const _Answers({required this.input});

  final Map<String, num> input;

  @override
  Widget build(BuildContext context) {
    // The tile draws its ink on the nearest material.
    return Material(
      type: MaterialType.transparency,
      child: ExpansionTile(
        title: const Text('What you entered', style: AppText.label),
        shape: const Border(),
        collapsedShape: const Border(),
        iconColor: AppColors.text,
        collapsedIconColor: AppColors.text,
        tilePadding: EdgeInsets.zero,
        childrenPadding: const EdgeInsets.only(bottom: 8),
        children: [
          for (final field in heartFields)
            if (input[field.key] case final value?)
              MergeSemantics(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 16,
                    children: [
                      Expanded(child: Text(field.label, style: AppText.note)),
                      Expanded(
                        child: Text(
                          field.describe(value),
                          textAlign: TextAlign.end,
                          style: AppText.label.copyWith(fontSize: 16),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
        ],
      ),
    );
  }
}
