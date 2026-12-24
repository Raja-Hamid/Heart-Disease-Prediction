class ModelResult {
  const ModelResult({
    required this.hasDisease,
    required this.probability,
    required this.accuracy,
  });

  final bool hasDisease;

  /// Estimated probability of heart disease, whatever the verdict is.
  final double probability;

  /// Cross-validated accuracy of the model.
  final double accuracy;
}

class PredictionResult {
  const PredictionResult({required this.logistic, required this.tree});

  /// Throws a [FormatException] if the response is not the expected shape.
  factory PredictionResult.fromJson(Object? json) {
    ModelResult read(String name) {
      final map = json is Map<String, dynamic> ? json : const {};
      final prediction = map['${name}_prediction'];
      final probability = map['${name}_probability'];
      final accuracy = map['${name}_accuracy'];
      if (prediction is! num || probability is! num || accuracy is! num) {
        throw FormatException('Missing or invalid "$name" result');
      }
      return ModelResult(
        hasDisease: prediction == 1,
        probability: probability.toDouble(),
        accuracy: accuracy.toDouble(),
      );
    }

    return PredictionResult(
      logistic: read('logistic'),
      tree: read('decision_tree'),
    );
  }

  final ModelResult logistic;
  final ModelResult tree;

  bool get modelsAgree => logistic.hasDisease == tree.hasDisease;
}
