// Web-only preview implementation. It returns a deterministic placeholder
// result and must not be treated as a real AI classification.
import 'dart:typed_data';

import '../data/banana_data.dart';
import '../models/banana_variety.dart';

class BananaPrediction {
  const BananaPrediction({
    required this.variety,
    required this.confidence,
    required this.scores,
    required this.isNonBanana,
    required this.alternatives,
    required this.hasCompleteTopThree,
  });

  final BananaVariety? variety;
  final int confidence;
  final List<double> scores;
  final bool isNonBanana;
  final List<PredictionAlternative> alternatives;
  final bool hasCompleteTopThree;
}

class BananaClassifier {
  Future<void> load() async {}

  Future<BananaPrediction> classify(Uint8List imageBytes) async {
    final index = _stablePreviewIndex(imageBytes);
    final scores = List<double>.filled(bananaVarieties.length, 0.02);
    scores[index] = 0.83;
    final alternatives = List.generate(bananaVarieties.length, (
      candidateIndex,
    ) {
      return PredictionAlternative(
        name: bananaVarieties[candidateIndex].name,
        score: (scores[candidateIndex] * 100).round(),
      );
    })..removeWhere(
      (candidate) => candidate.name == bananaVarieties[index].name,
    );
    alternatives.sort((a, b) => b.score.compareTo(a.score));

    return BananaPrediction(
      variety: bananaVarieties[index],
      confidence: 83,
      scores: scores,
      isNonBanana: false,
      alternatives: alternatives.take(2).toList(growable: false),
      hasCompleteTopThree: false,
    );
  }

  int _stablePreviewIndex(Uint8List imageBytes) {
    if (imageBytes.isEmpty) return 0;

    var hash = 0;
    for (var index = 0; index < imageBytes.length; index += 97) {
      hash = (hash + imageBytes[index]) % bananaVarieties.length;
    }
    return hash;
  }

  void close() {}
}
