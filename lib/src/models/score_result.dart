enum ScoreKind { cvQuality, jobMatch }

class ScoreMetric {
  const ScoreMetric({
    required this.label,
    required this.value,
    required this.weight,
    required this.explanation,
  });

  final String label;
  final int value;
  final int weight;
  final String explanation;
}

class ScoreSuggestion {
  const ScoreSuggestion({
    required this.title,
    required this.explanation,
    required this.estimatedGain,
    this.needsEvidence = false,
  });

  final String title;
  final String explanation;
  final int estimatedGain;
  final bool needsEvidence;
}

class ScoreResult {
  const ScoreResult({
    required this.kind,
    required this.title,
    required this.subtitle,
    required this.overall,
    required this.metrics,
    required this.suggestions,
    this.isAvailable = true,
  });

  factory ScoreResult.unavailable({
    required ScoreKind kind,
    required String title,
    required String subtitle,
  }) {
    return ScoreResult(
      kind: kind,
      title: title,
      subtitle: subtitle,
      overall: 0,
      metrics: const <ScoreMetric>[],
      suggestions: const <ScoreSuggestion>[],
      isAvailable: false,
    );
  }

  final ScoreKind kind;
  final String title;
  final String subtitle;
  final int overall;
  final List<ScoreMetric> metrics;
  final List<ScoreSuggestion> suggestions;
  final bool isAvailable;
}
