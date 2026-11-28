// Real classification is currently available only on supported native
// platforms. Never replace an unavailable model with a fabricated prediction.
import 'dart:typed_data';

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
    throw UnsupportedError(
      'Real image classification is available in the BananaID mobile app.',
    );
  }

  Future<void> close() async {}
}
