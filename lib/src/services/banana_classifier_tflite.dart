// Native image inference: prepares a 224x224 RGB tensor, runs the bundled
// TensorFlow Lite model, then maps output scores to the app's variety labels.
import 'dart:typed_data';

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
  static const String _modelPath =
      'assets/banana_classifier_mobilenetv3small_experiment_b.tflite';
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

  Future<void> load() async {
    // Cache the interpreter so later scans do not reload model weights.
    _interpreter ??= await Interpreter.fromAsset(_modelPath);
  }

  Future<BananaPrediction> classify(Uint8List imageBytes) async {
    // Prepare the input tensor, run the model, and interpret its output scores.
    await load();

    final sourceImage = img.decodeImage(imageBytes);
    if (sourceImage == null) {
      throw const FormatException('Unable to decode selected image.');
    }

    final resized = img.copyResize(
      sourceImage,
      width: _imageSize,
      height: _imageSize,
      interpolation: img.Interpolation.nearest,
    );

    final input = _buildInput(resized);
    final output = [List<double>.filled(_modelLabels.length, 0)];
    _interpreter!.run(input, output);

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

  List<List<List<List<double>>>> _buildInput(img.Image image) {
    // Tensor dimensions are [batch, height, width, RGB channels].
    return [
      List.generate(
        _imageSize,
        (y) => List.generate(_imageSize, (x) {
          final pixel = image.getPixel(x, y);
          return [
            (pixel.r / 127.5) - 1.0,
            (pixel.g / 127.5) - 1.0,
            (pixel.b / 127.5) - 1.0,
          ];
        }),
      ),
    ];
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

  void close() {
    _interpreter?.close();
    _interpreter = null;
  }
}
