import 'package:flutter/material.dart';

import '../models/prediction_result.dart';
import '../theme.dart';
import '../widgets/disclaimer.dart';
import '../widgets/gradient_scaffold.dart';

class ResultScreen extends StatelessWidget {
  const ResultScreen({super.key, required this.result});

  final PredictionResult result;

  @override
  Widget build(BuildContext context) {
    return GradientScaffold(
      title: 'Prediction Result',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Summary(result: result),
          const SizedBox(height: 16),
          _ModelCard(title: 'Logistic Regression', model: result.logistic),
          const SizedBox(height: 16),
          _ModelCard(title: 'Decision Tree', model: result.tree),
          const SizedBox(height: 24),
          const Disclaimer(),
        ],
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.result});

  final PredictionResult result;

  @override
  Widget build(BuildContext context) {
    final (icon, color, title, detail) = switch (result) {
      PredictionResult(modelsAgree: false) => (
        Icons.help_outline,
        AppColors.inconclusive,
        'Inconclusive',
        'The two models disagree. Logistic regression has been the more '
            'accurate of the two in testing, but treat this result with care.',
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
      children: [
        Icon(icon, color: color, size: 64),
        const SizedBox(height: 8),
        Text(
          title,
          style: TextStyle(
            fontSize: 30,
            color: color,
            fontWeight: FontWeight.bold,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        Text(
          detail,
          style: const TextStyle(
            fontSize: 16,
            color: Colors.white,
            height: 1.4,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

class _ModelCard extends StatelessWidget {
  const _ModelCard({required this.title, required this.model});

  final String title;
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
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withAlpha(25),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withAlpha(50)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            model.hasDisease ? 'Higher risk' : 'Lower risk',
            style: const TextStyle(color: Colors.white, fontSize: 18),
          ),
          const SizedBox(height: 4),
          Text(
            'Estimated chance of heart disease: $_probability',
            style: const TextStyle(color: Colors.white, fontSize: 18),
          ),
          const SizedBox(height: 4),
          Text(
            'Right for about ${(model.accuracy * 100).round()} in 100 people '
            'in testing',
            style: const TextStyle(color: Colors.white70, fontSize: 14),
          ),
        ],
      ),
    );
  }
}
