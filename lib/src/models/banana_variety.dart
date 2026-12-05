// Data types shared by the variety guide, classifier results, and scan history.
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
    this.cloudId,
    this.feedbackStatus = ScanFeedbackStatus.unanswered,
    this.correctedLabel,
    this.imageThumbnailBase64,
    this.alternatives = const [],
    this.hasCompleteTopThree = false,
    this.geminiInsight,
    this.modelPredictionLabel,
    this.modelPredictionConfidence,
    this.geminiStatus = 'not_configured',
  });

  final BananaVariety variety;
  final int confidence;
  final String dateLabel;
  final String source;
  final bool verified;
  final int? scanResultId;
  final String? cloudId;
  final ScanFeedbackStatus feedbackStatus;
  final String? correctedLabel;
  final String? imageThumbnailBase64;
  final List<PredictionAlternative> alternatives;
  final bool hasCompleteTopThree;
  final GeminiScanInsight? geminiInsight;
  final String? modelPredictionLabel;
  final int? modelPredictionConfidence;
  final String geminiStatus;

  /// How close the top two scores must be before the winner stops being a real
  /// preference. 8 points is roughly a tenth of the scale: at that distance two
  /// varieties are being guessed, not distinguished.
  static const narrowLeadThreshold = 8;

  /// The next-best candidate, when the model returned a ranked list.
  PredictionAlternative? get runnerUp =>
      alternatives.isEmpty ? null : alternatives.first;

  /// True when the lead over the runner-up is too small to report as a decision.
  /// A score of 88% against 85% describes an uncertain photo just as much as a
  /// score of 60% does, and the app used to treat only the second case as uncertain.
  bool get hasNarrowLead {
    final next = runnerUp;
    if (next == null) return false;
    return confidence - next.score <= narrowLeadThreshold;
  }

  /// The score below which a single answer is not worth reporting on its own. Matches
  /// the threshold the result screen uses for its "review suggested" hint.
  static const reviewThreshold = 70;

  /// True when this photo should be shown as a comparison rather than an answer.
  /// Two independent ways to be unsure: the lead is tiny, or the best score is simply
  /// low. A 51% answer against a 38% runner-up is the second kind, and used to slip
  /// through as if it were confident.
  bool get isUncertain =>
      hasNarrowLead || (runnerUp != null && confidence < reviewThreshold);

  ScanResult copyWith({
    int? scanResultId,
    String? cloudId,
    ScanFeedbackStatus? feedbackStatus,
    String? correctedLabel,
    bool clearCorrectedLabel = false,
  }) {
    return ScanResult(
      variety: variety,
      confidence: confidence,
      dateLabel: dateLabel,
      source: source,
      verified: verified,
      scanResultId: scanResultId ?? this.scanResultId,
      cloudId: cloudId ?? this.cloudId,
      feedbackStatus: feedbackStatus ?? this.feedbackStatus,
      correctedLabel:
          clearCorrectedLabel ? null : correctedLabel ?? this.correctedLabel,
      imageThumbnailBase64: imageThumbnailBase64,
      alternatives: alternatives,
      hasCompleteTopThree: hasCompleteTopThree,
      geminiInsight: geminiInsight,
      modelPredictionLabel: modelPredictionLabel,
      modelPredictionConfidence: modelPredictionConfidence,
      geminiStatus: geminiStatus,
    );
  }
}

class GeminiScanInsight {
  const GeminiScanInsight({
    this.suggestedVariety,
    required this.reason,
    required this.ripeness,
    required this.storageTip,
  });

  final String? suggestedVariety;
  final String reason;
  final String ripeness;
  final String storageTip;

  Map<String, Object?> toJson() => {
    'suggestedVariety': suggestedVariety,
    'reason': reason,
    'ripeness': ripeness,
    'storageTip': storageTip,
  };

  factory GeminiScanInsight.fromJson(Map<String, dynamic> json) {
    return GeminiScanInsight(
      suggestedVariety: json['suggestedVariety'] as String?,
      reason: json['reason'] as String? ?? '',
      ripeness: json['ripeness'] as String? ?? 'Uncertain',
      storageTip: json['storageTip'] as String? ?? '',
    );
  }
}

// flutter run -d A6UOEYIZ8PH6INON --dart-define="GEMINI_API_KEY=$env:GEMINI_API_KEY"