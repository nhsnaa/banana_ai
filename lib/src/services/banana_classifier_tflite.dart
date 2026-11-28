// Native image inference: prepares a 224x224 RGB tensor for the bundled
// ResNet50 model, then maps output scores to the app's variety labels.
import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';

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
  static const String _modelPath = 'assets/bananaid_resnet50.tflite';
  static const int _imageSize = 224;

  static const List<String> _modelLabels = [
    'Cavendish',
    'Mas Pisang',
    'Pisang Raja Udang',
    'Pisang Shaba',
    'Pisang Tanduk',
    'non-banana',
  ];

  Interpreter? _interpreter;
  IsolateInterpreter? _isolateInterpreter;

  Future<void> load() async {
    // Cache the interpreter so later scans do not reload model weights.
    if (_interpreter != null && _isolateInterpreter != null) return;

    final interpreter = _interpreter ?? await Interpreter.fromAsset(_modelPath);
    final isolateInterpreter = await IsolateInterpreter.create(
      address: interpreter.address,
      debugName: 'BananaClassifierIsolate',
    );
    _interpreter = interpreter;
    _isolateInterpreter = isolateInterpreter;
  }

  Future<BananaPrediction> classify(Uint8List imageBytes) async {
    // Prepare the input tensor, run the model, and interpret its output scores.
    await load();

    final input = await compute(
      _prepareModelInput,
      imageBytes,
      debugLabel: 'banana-image-preprocess',
    );
    final output = [List<double>.filled(_modelLabels.length, 0)];
    await _isolateInterpreter!.run(input, output);

    final scores = output.first;
    debugPrint(
      'Banana model scores: ${List.generate(_modelLabels.length, (index) => '${_modelLabels[index]} ${(scores[index] * 100).toStringAsFixed(1)}%').join(' | ')}',
    );
    final bestIndex = _bestScoreIndex(scores);
    final label = _modelLabels[bestIndex];
    final isNonBanana = label == 'non-banana';

    return BananaPrediction(
      variety: isNonBanana ? null : _varietyForLabel(label),
      confidence: (scores[bestIndex] * 100).round().clamp(0, 100).toInt(),
      scores: scores,
      isNonBanana: isNonBanana,
      alternatives: _alternativesFor(scores, bestIndex),
      hasCompleteTopThree: true,
    );
  }

  List<PredictionAlternative> _alternativesFor(
    List<double> scores,
    int bestIndex,
  ) {
    final candidates = <PredictionAlternative>[];
    for (var index = 0; index < _modelLabels.length; index++) {
      if (index == bestIndex) continue;
      final label = _modelLabels[index];
      candidates.add(
        PredictionAlternative(
          name:
              label == 'non-banana'
                  ? 'Non-banana'
                  : _varietyForLabel(label).name,
          score: (scores[index] * 100).round().clamp(0, 100).toInt(),
        ),
      );
    }
    candidates.sort((a, b) => b.score.compareTo(a.score));
    return candidates.take(2).toList(growable: false);
  }

  int _bestScoreIndex(List<double> scores) {
    var bestIndex = 0;
    var bestScore = scores.first;

    for (var index = 1; index < scores.length; index++) {
      if (scores[index] > bestScore) {
        bestIndex = index;
        bestScore = scores[index];
      }
    }

    return bestIndex;
  }

  BananaVariety _varietyForLabel(String label) {
    return bananaVarieties.firstWhere(
      (variety) => _normalize(variety.name) == _normalize(label),
      orElse: () => bananaVarieties.first,
    );
  }

  String _normalize(String value) {
    return value
        .toLowerCase()
        .replaceAll('pisang ', '')
        .replaceAll(' pisang', '')
        .trim();
  }

  Future<void> close() async {
    await _isolateInterpreter?.close();
    _isolateInterpreter = null;
    _interpreter?.close();
    _interpreter = null;
  }
}

List<List<List<List<double>>>> _prepareModelInput(Uint8List imageBytes) {
  const imageSize = BananaClassifier._imageSize;
  final sourceImage = img.decodeImage(imageBytes);
  if (sourceImage == null) {
    throw const FormatException('Unable to decode selected image.');
  }

  final resized = img.copyResize(
    sourceImage,
    width: imageSize,
    height: imageSize,
    interpolation: img.Interpolation.nearest,
  );

  // Tensor dimensions are [batch, height, width, RGB channels].
  return [
    List.generate(
      imageSize,
      (y) => List.generate(imageSize, (x) {
        final pixel = resized.getPixel(x, y);
        return [pixel.r.toDouble(), pixel.g.toDouble(), pixel.b.toDouble()];
      }),
    ),
  ];
}
