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

class ScanResult {
  const ScanResult({
    required this.variety,
    required this.confidence,
    required this.dateLabel,
    required this.source,
    this.verified = true,
    this.scanResultId,
    this.userConfirmed = false,
    this.imageThumbnailBase64,
  });

  final BananaVariety variety;
  final int confidence;
  final String dateLabel;
  final String source;
  final bool verified;
  final int? scanResultId;
  final bool userConfirmed;
  final String? imageThumbnailBase64;

  ScanResult copyWith({
    int? scanResultId,
    bool? userConfirmed,
  }) {
    return ScanResult(
      variety: variety,
      confidence: confidence,
      dateLabel: dateLabel,
      source: source,
      verified: verified,
      scanResultId: scanResultId ?? this.scanResultId,
      userConfirmed: userConfirmed ?? this.userConfirmed,
      imageThumbnailBase64: imageThumbnailBase64,
    );
  }
}
