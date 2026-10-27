import 'package:flutter/material.dart';

class BananaVariety {
  const BananaVariety({
    required this.name,
    required this.imageAsset,
    required this.scientificName,
    required this.category,
    required this.description,
    required this.flavour,
    required this.texture,
    required this.commonUses,
    required this.funFact,
    required this.length,
    required this.visualFeatures,
    required this.ripenessCue,
    required this.ripenessSummary,
    required this.reference,
    required this.color,
  });

  final String name;
  final String imageAsset;
  final String scientificName;
  final String category;
  final String description;
  final String flavour;
  final String texture;
  final List<String> commonUses;
  final String funFact;
  final String length;
  final String visualFeatures;
  final String ripenessCue;
  final String ripenessSummary;
  final String reference;
  final Color color;
}

class PredictionAlternative {
  const PredictionAlternative({required this.name, required this.score});

  final String name;
  final int score;
}

enum ScanFeedbackStatus { unanswered, correct, incorrect, unsure }

ScanFeedbackStatus scanFeedbackStatusFromStorage(Object? value) {
  return ScanFeedbackStatus.values.firstWhere(
    (status) => status.name == value,
    orElse: () => ScanFeedbackStatus.unanswered,
  );
}

class ScanResult {
  const ScanResult({
    required this.variety,
    required this.confidence,
    required this.dateLabel,
    required this.source,
    this.verified = true,
    this.scanResultId,
    this.feedbackStatus = ScanFeedbackStatus.unanswered,
    this.imageThumbnailBase64,
    this.alternatives = const [],
    this.hasCompleteTopThree = false,
  });

  final BananaVariety variety;
  final int confidence;
  final String dateLabel;
  final String source;
  final bool verified;
  final int? scanResultId;
  final ScanFeedbackStatus feedbackStatus;
  final String? imageThumbnailBase64;
  final List<PredictionAlternative> alternatives;
  final bool hasCompleteTopThree;

  ScanResult copyWith({int? scanResultId, ScanFeedbackStatus? feedbackStatus}) {
    return ScanResult(
      variety: variety,
      confidence: confidence,
      dateLabel: dateLabel,
      source: source,
      verified: verified,
      scanResultId: scanResultId ?? this.scanResultId,
      feedbackStatus: feedbackStatus ?? this.feedbackStatus,
      imageThumbnailBase64: imageThumbnailBase64,
      alternatives: alternatives,
      hasCompleteTopThree: hasCompleteTopThree,
    );
  }
}
