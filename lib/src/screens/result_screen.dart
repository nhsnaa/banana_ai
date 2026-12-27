// Shows one classification result, its confidence/alternatives, and the
// user's correctness feedback. It receives results; it does not run inference.
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../data/banana_data.dart';
import '../models/banana_variety.dart';
import '../theme/app_colors.dart';
import '../widgets/app_card.dart';
import '../widgets/banana_art.dart';
import 'variety_detail_screen.dart';

class ResultScreen extends StatelessWidget {
  const ResultScreen({
    super.key,
    this.imageBytes,
    this.source,
    this.result,
    this.onScanAgain,
    this.onFeedbackChanged,
    this.onDeleteScan,
    this.isHistoryView = false,
  });

  final Uint8List? imageBytes;
  final String? source;
  final ScanResult? result;
  final VoidCallback? onScanAgain;
  final Future<void> Function(
    ScanFeedbackStatus status,
    String? correctedLabel,
  )?
  onFeedbackChanged;
  final Future<void> Function()? onDeleteScan;
  final bool isHistoryView;

  @override
  Widget build(BuildContext context) {
    final result = this.result;
    if (result == null) {
      return const _NoResultView();
    }

    final subtitle = isHistoryView ? result.dateLabel : 'AI analysis complete';
    final needsReview = result.confidence < 70;
    final confidenceColor = needsReview ? AppColors.gold : AppColors.freshGreen;
    final geminiSuggestion = result.geminiInsight?.suggestedVariety;
    final geminiFlagsUnsupportedVariety = _isUnsupportedGeminiSuggestion(
      geminiSuggestion,
    );
    final hasModelGeminiDisagreement =
        geminiSuggestion != null &&
        result.modelPredictionLabel != null &&
        _normalizeSpeciesLabel(geminiSuggestion) !=
            _normalizeSpeciesLabel(result.modelPredictionLabel!);
    final shouldSuggestAnotherPhoto =
        !isHistoryView && (needsReview || hasModelGeminiDisagreement);

    return Scaffold(
      body: _ResultPageSurface(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
            children: [
              _ScreenHeader(
                title: isHistoryView ? 'Saved Scan' : 'Identification Result',
                subtitle: subtitle,
                showBackButton: isHistoryView,
                onShare: () => _shareResult(context, result),
                onDelete:
                    isHistoryView && onDeleteScan != null
                        ? () => _confirmDelete(context)
                        : null,
              ),
              SizedBox(height: 14),
              _ResultHero(
                imageBytes: imageBytes,
                result: result,
                confidenceColor: confidenceColor,
                needsReview: needsReview,
                isHistoryView: isHistoryView,
              ),
              if (geminiFlagsUnsupportedVariety) ...[
                SizedBox(height: 12),
                _UnsupportedVarietyNotice(),
              ],
              SizedBox(height: isHistoryView ? 16 : 10),
              if (!isHistoryView)
                _ScanMetaRow(
                  source: source ?? result.source,
                  isSaved: result.scanResultId != null,
                ),
              SizedBox(height: 16),
              if (isHistoryView) ...[
                _IdentificationSummary(result: result),
                SizedBox(height: 12),
              ],
              _ConfidencePanel(
                result: result,
                color: confidenceColor,
                needsReview: needsReview,
                hasNarrowLead: result.hasNarrowLead,
                alternatives: result.alternatives,
                showAlternatives: !isHistoryView,
              ),
              // Shown in History as well: the runner-up list is stored with every scan
              // (alternatives_json), so an old ambiguous scan can still be compared.
              if (result.isUncertain) ...[
                SizedBox(height: 12),
                _DistinguishingCard(result: result),
              ],
              if (shouldSuggestAnotherPhoto && onScanAgain != null) ...[
                SizedBox(height: 12),
                _PhotoRecoveryCard(
                  hasModelGeminiDisagreement: hasModelGeminiDisagreement,
                  onTryAgain: onScanAgain!,
                ),
              ],
              SizedBox(height: 12),
              _GeminiInsightPanel(result: result),
              if (isHistoryView) ...[
                SizedBox(height: 12),
                _TopPredictionsPanel(result: result),
              ],
              SizedBox(height: 12),
              if (onFeedbackChanged != null)
                _ScanFeedbackCard(
                  result: result,
                  onFeedbackChanged: onFeedbackChanged,
                ),
              SectionTitle(title: 'Variety snapshot'),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _SnapshotChip(
                    icon: Icons.straighten,
                    label: _typicalLength(result.variety.length),
                    color: AppColors.blue,
                  ),
                  _SnapshotChip(
                    icon: Icons.category_outlined,
                    label: result.variety.category,
                    color: AppColors.gold,
                  ),
                  _SnapshotChip(
                    icon: Icons.restaurant_outlined,
                    label: result.variety.commonUses.first,
                    color: AppColors.freshGreen,
                  ),
                  _SnapshotChip(
                    icon: Icons.wb_sunny_outlined,
                    label: result.variety.ripenessSummary,
                    color: AppColors.purple,
                  ),
                ],
              ),
              SectionTitle(title: 'Actions'),
              if (!isHistoryView && !shouldSuggestAnotherPhoto) ...[
                FilledButton.icon(
                  onPressed: onScanAgain,
                  icon: Icon(Icons.camera_alt, size: 20),
                  label: Text(
                    'Scan Another Image',
                    style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14.5),
                  ),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(54),
                    backgroundColor: AppColors.gold,
                    foregroundColor: AppColors.background,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
                SizedBox(height: 10),
              ],
              OutlinedButton.icon(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder:
                          (_) => VarietyDetailScreen(variety: result.variety),
                    ),
                  );
                },
                icon: Icon(Icons.menu_book_outlined, size: 20),
                label: Text(
                  'Explore Variety Details',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                ),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(54),
                  foregroundColor: AppColors.text,
                  backgroundColor: AppColors.cardAlt.withValues(alpha: 0.35),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  side: BorderSide(
                    color: AppColors.text.withValues(alpha: 0.18),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _shareResult(BuildContext context, ScanResult result) async {
    final text = '''BananaID identification result

Predicted variety: ${result.variety.name}
Model score: ${result.confidence}% (not a guarantee of accuracy)
Category: ${result.variety.category}
Typical size: ${result.variety.length.replaceFirst('Typical ', '')}
Best use: ${result.variety.commonUses.first}

This result is an AI prediction from a submitted image.''';

    try {
      await Share.share(text, subject: 'BananaID identification result');
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to open sharing options. Please try again.'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  String _typicalLength(String value) {
    final length = value.replaceFirst('Typical ', '').trim();
    if (length.toLowerCase() == 'size varies') return 'Varies';
    return length;
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder:
          (dialogContext) => AlertDialog(
            backgroundColor: AppColors.card,
            title: Text('Delete saved scan?'),
            content: Text(
              'This scan will be removed from this device\'s history.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.danger,
                ),
                child: Text('Delete'),
              ),
            ],
          ),
    );
    if (shouldDelete != true || onDeleteScan == null) return;

    try {
      await onDeleteScan!();
      if (context.mounted) Navigator.of(context).pop();
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not delete this scan. Please try again.'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }
}

class _GeminiInsightPanel extends StatelessWidget {
  const _GeminiInsightPanel({required this.result});

  final ScanResult result;

  @override
  Widget build(BuildContext context) {
    final insight = result.geminiInsight;
    if (insight == null) {
      final isConfigured = result.geminiStatus != 'not_configured';
      return AppCard(
        color: AppColors.cardAlt,
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              isConfigured ? Icons.cloud_off_outlined : Icons.key_outlined,
              color: isConfigured ? AppColors.gold : AppColors.muted,
            ),
            SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isConfigured
                        ? 'Gemini unavailable'
                        : 'Gemini not configured',
                    style: TextStyle(
                      color: AppColors.text,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    isConfigured
                        ? 'No response this time. Showing the on-device result.'
                        : 'No API key in this build. Showing the on-device result.',
                    style: TextStyle(color: AppColors.muted, height: 1.35),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    final suggestedVariety = insight.suggestedVariety;
    final modelLabel = result.modelPredictionLabel;
    final modelScore = result.modelPredictionConfidence;
    final hasSpeciesAgreement =
        suggestedVariety != null &&
        modelLabel != null &&
        _normalizeSpeciesLabel(suggestedVariety) ==
            _normalizeSpeciesLabel(modelLabel);
    final ripenessIndex = _ripenessIndex(insight.ripeness);
    final ripenessColor =
        ripenessIndex < 0 ? AppColors.muted : _ripenessColors[ripenessIndex];

    return AppCard(
      color: AppColors.cardAlt,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: AppColors.gold.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  Icons.auto_awesome,
                  color: AppColors.gold,
                  size: 18,
                ),
              ),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Gemini additional insight',
                  style: TextStyle(
                    color: AppColors.text,
                    fontWeight: FontWeight.w900,
                    fontSize: 15,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.freshGreen.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'LIVE',
                  style: TextStyle(
                    color: AppColors.freshGreen,
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          if (suggestedVariety != null && modelLabel != null) ...[
            SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: (hasSpeciesAgreement
                        ? AppColors.freshGreen
                        : AppColors.gold)
                    .withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: (hasSpeciesAgreement
                          ? AppColors.freshGreen
                          : AppColors.gold)
                      .withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    hasSpeciesAgreement
                        ? Icons.check_circle_outline
                        : Icons.compare_arrows_rounded,
                    color:
                        hasSpeciesAgreement
                            ? AppColors.freshGreen
                            : AppColors.gold,
                    size: 18,
                  ),
                  SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      hasSpeciesAgreement
                          ? 'The on-device model and Gemini both suggest $modelLabel.'
                          : 'The suggestions differ. The on-device model remains the primary result.',
                      style: TextStyle(
                        color: AppColors.text,
                        fontSize: 12,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (modelLabel != null) ...[
            SizedBox(height: 14),
            _SourceResultRow(
              icon: Icons.memory_rounded,
              tint: AppColors.blue,
              source: 'On-device model',
              label: modelLabel,
              detail: modelScore == null ? null : 'Model score $modelScore%',
            ),
          ],
          if (suggestedVariety != null) ...[
            SizedBox(height: 14),
            _SourceResultRow(
              icon: Icons.auto_awesome,
              tint: AppColors.gold,
              source: 'Gemini suggestion',
              label: suggestedVariety,
            ),
            if (insight.reason.isNotEmpty) ...[
              Padding(
                padding: const EdgeInsets.only(left: 44, top: 7),
                child: Text(
                  insight.reason,
                  style: TextStyle(color: AppColors.muted, height: 1.45),
                ),
              ),
            ],
          ],
          SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.fromLTRB(14, 13, 14, 14),
            decoration: BoxDecoration(
              color: ripenessColor.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: ripenessColor.withValues(alpha: 0.30),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.wb_sunny_outlined,
                      color: ripenessColor,
                      size: 17,
                    ),
                    SizedBox(width: 8),
                    Text(
                      'Ripeness from photo',
                      style: TextStyle(
                        color: AppColors.text,
                        fontWeight: FontWeight.w900,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 7),
                Text(
                  insight.ripeness,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: ripenessColor,
                    fontWeight: FontWeight.w900,
                    fontSize: 15,
                    height: 1.3,
                  ),
                ),
                SizedBox(height: 12),
                _RipenessTrack(activeIndex: ripenessIndex),
                if (insight.storageTip.isNotEmpty) ...[
                  SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.background.withValues(alpha: 0.55),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.tips_and_updates_outlined,
                          color: AppColors.gold,
                          size: 17,
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            insight.storageTip,
                            style: TextStyle(
                              color: AppColors.text,
                              fontSize: 12.5,
                              height: 1.45,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                SizedBox(height: 10),
                Text(
                  'Visual estimate only. Ripeness is not measured by the app.',
                  style: TextStyle(
                    color: AppColors.muted,
                    fontSize: 11,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

const _ripenessLabels = ['Green', 'Turning', 'Ripe', 'Overripe'];
const _ripenessColors = [
  Color(0xFF36C275),
  Color(0xFF9BCB42),
  Color(0xFFFFC533),
  Color(0xFFEB8A32),
];

int _ripenessIndex(String label) {
  final value = label.toLowerCase();
  if (value.contains('uncertain') || value.contains('unclear')) return -1;
  if (value.contains('overripe') || value.contains('over-ripe')) return 3;
  if (value.contains('unripe') || value.contains('green')) return 0;
  if (value.contains('turn')) return 1;
  if (value.contains('ripe') || value.contains('yellow')) return 2;
  return -1;
}

class _SourceResultRow extends StatelessWidget {
  const _SourceResultRow({
    required this.icon,
    required this.tint,
    required this.source,
    required this.label,
    this.detail,
  });

  final IconData icon;
  final Color tint;
  final String source;
  final String label;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: tint.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(icon, color: tint, size: 18),
        ),
        SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      source,
                      style: TextStyle(color: AppColors.muted, fontSize: 11),
                    ),
                  ),
                  if (detail != null) ...[
                    SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        detail!,
                        textAlign: TextAlign.end,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: tint, fontSize: 11),
                      ),
                    ),
                  ],
                ],
              ),
              SizedBox(height: 3),
              Text(
                label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: AppColors.text,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _RipenessTrack extends StatelessWidget {
  const _RipenessTrack({required this.activeIndex});

  final int activeIndex;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(_ripenessLabels.length, (index) {
        final selected = index == activeIndex;
        final color = _ripenessColors[index];
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: index == 3 ? 0 : 6),
            child: Column(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  height: selected ? 12 : 8,
                  decoration: BoxDecoration(
                    color: selected ? color : color.withValues(alpha: 0.25),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                SizedBox(height: 5),
                Text(
                  _ripenessLabels[index],
                  maxLines: 1,
                  overflow: TextOverflow.clip,
                  style: TextStyle(
                    color: selected ? color : AppColors.muted,
                    fontSize: 10,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        );
      }),
    );
  }
}

class _SnapshotChip extends StatelessWidget {
  const _SnapshotChip({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 320),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withValues(alpha: 0.24)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(icon, size: 15, color: color),
          ),
          SizedBox(width: 9),
          Flexible(
            child: Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: AppColors.text,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ScanMetaRow extends StatelessWidget {
  const _ScanMetaRow({required this.source, required this.isSaved});

  final String source;
  final bool isSaved;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Row(
            children: [
              Icon(
                source.toLowerCase() == 'camera'
                    ? Icons.camera_alt_outlined
                    : Icons.photo_outlined,
                color: AppColors.muted,
                size: 16,
              ),
              SizedBox(width: 7),
              // Flexible so a long source label or a large system text size shrinks
              // the text instead of overflowing the row.
              Flexible(
                child: Text(
                  '$source photo',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: AppColors.muted,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (isSaved) ...[
          SizedBox(width: 8),
          Icon(Icons.check_circle_outline, color: AppColors.mint, size: 16),
          SizedBox(width: 6),
          Text(
            'Saved to History',
            style: TextStyle(
              color: AppColors.mint,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ],
    );
  }
}

class _IdentificationSummary extends StatelessWidget {
  const _IdentificationSummary({required this.result});

  final ScanResult result;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.fact_check_outlined, color: AppColors.freshGreen),
              SizedBox(width: 9),
              Text(
                'Identification Summary',
                style: TextStyle(
                  color: AppColors.text,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _SummaryField(
                  label: 'Variety',
                  value: result.variety.name,
                ),
              ),
              SizedBox(width: 14),
              Expanded(
                child: _SummaryField(
                  label: 'Scientific name',
                  value: result.variety.scientificName,
                ),
              ),
            ],
          ),
          SizedBox(height: 13),
          Divider(height: 1, color: AppColors.border),
          SizedBox(height: 13),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _SummaryField(
                  label: 'Category',
                  value: result.variety.category,
                ),
              ),
              SizedBox(width: 14),
              Expanded(
                child: _SummaryField(
                  label: 'Scan method',
                  value: result.source,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SummaryField extends StatelessWidget {
  const _SummaryField({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(color: AppColors.muted, fontSize: 12)),
        SizedBox(height: 4),
        Text(
          value,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(color: AppColors.text, fontWeight: FontWeight.w800),
        ),
      ],
    );
  }
}

class _ScanFeedbackCard extends StatefulWidget {
  const _ScanFeedbackCard({required this.result, this.onFeedbackChanged});

  final ScanResult result;
  final Future<void> Function(
    ScanFeedbackStatus status,
    String? correctedLabel,
  )?
  onFeedbackChanged;

  @override
  State<_ScanFeedbackCard> createState() => _ScanFeedbackCardState();
}

class _ScanFeedbackCardState extends State<_ScanFeedbackCard> {
  late ScanFeedbackStatus _status;
  late String? _correctedLabel;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _status = widget.result.feedbackStatus;
    _correctedLabel = widget.result.correctedLabel;
  }

  @override
  void didUpdateWidget(covariant _ScanFeedbackCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.result.feedbackStatus != widget.result.feedbackStatus) {
      _status = widget.result.feedbackStatus;
    }
    if (oldWidget.result.correctedLabel != widget.result.correctedLabel) {
      _correctedLabel = widget.result.correctedLabel;
    }
  }

  Future<void> _requestStatus(ScanFeedbackStatus status) async {
    String? correctedLabel;
    if (status == ScanFeedbackStatus.incorrect) {
      correctedLabel = await _chooseCorrectLabel();
      if (!mounted || correctedLabel == null) return;
    }
    await _setStatus(status, correctedLabel: correctedLabel);
  }

  Future<String?> _chooseCorrectLabel() async {
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder:
          (sheetContext) => SafeArea(
            top: false,
            child: Container(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.76,
              ),
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(28),
                ),
                border: Border.all(color: AppColors.border),
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                  Center(
                    child: Container(
                      width: 38,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.muted.withValues(alpha: 0.48),
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  ),
                  SizedBox(height: 20),
                  Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: AppColors.gold.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(
                          Icons.edit_note_rounded,
                          color: AppColors.gold,
                        ),
                      ),
                      SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Suggest the correct variety',
                          style: TextStyle(
                            color: AppColors.text,
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 10),
                  Text(
                    'Your suggestion is stored with this scan for review. It does not change the active model immediately.',
                    style: TextStyle(color: AppColors.muted, height: 1.4),
                  ),
                  SizedBox(height: 16),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ...bananaVarieties
                          .where(
                            (variety) =>
                                variety.name != widget.result.variety.name,
                          )
                          .map(
                            (variety) => _CorrectionOption(
                              icon: Icons.spa_outlined,
                              label: variety.name,
                              onTap:
                                  () => Navigator.of(
                                    sheetContext,
                                  ).pop(variety.name),
                            ),
                          ),
                      _CorrectionOption(
                        icon: Icons.block_outlined,
                        iconColor: AppColors.danger,
                        label: 'Non-banana',
                        onTap:
                            () => Navigator.of(sheetContext).pop('Non-banana'),
                      ),
                    ],
                  ),
                ],
                ),
              ),
            ),
          ),
    );
  }

  Future<void> _setStatus(
    ScanFeedbackStatus status, {
    String? correctedLabel,
  }) async {
    final sameResponse =
        status == _status &&
        (status != ScanFeedbackStatus.incorrect ||
            correctedLabel == _correctedLabel);
    if (widget.onFeedbackChanged == null || _isSaving || sameResponse) {
      return;
    }
    setState(() => _isSaving = true);
    try {
      await widget.onFeedbackChanged!(status, correctedLabel);
      if (!mounted) return;
      setState(() {
        _status = status;
        _correctedLabel = correctedLabel;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            status == ScanFeedbackStatus.incorrect
                ? 'Your suggested correction was saved with this scan.'
                : 'Your response was saved with this scan.',
          ),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.cardAlt,
        ),
      );
    } catch (error) {
      debugPrint('Unable to update scan feedback: $error');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not update this result. Please try again.'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.danger,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final canRespond =
        widget.onFeedbackChanged != null && widget.result.scanResultId != null;
    final statusColor = _scanStatusColor(_status);
    return AppCard(
      color:
          _status == ScanFeedbackStatus.unanswered
              ? AppColors.card
              : AppColors.cardAlt,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 260),
                switchInCurve: Curves.easeOutBack,
                switchOutCurve: Curves.easeIn,
                transitionBuilder:
                    (child, animation) => ScaleTransition(
                      scale: animation,
                      child: FadeTransition(opacity: animation, child: child),
                    ),
                child: Icon(
                  _scanStatusIcon(_status),
                  key: ValueKey(_status),
                  color: statusColor,
                ),
              ),
              SizedBox(width: 9),
              Expanded(
                child: Text(
                  'Help improve future model versions',
                  style: TextStyle(
                    color: AppColors.text,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 7),
          Text(
            _status == ScanFeedbackStatus.unanswered
                ? 'Was ${widget.result.variety.name} identified correctly?'
                : 'Response recorded: ${_scanStatusLabel(_status)}. Reviewed feedback may guide a future model update; it does not change the active model.',
            style: TextStyle(color: AppColors.muted, height: 1.35),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutCubic,
            child:
                _status == ScanFeedbackStatus.unanswered
                    ? SizedBox.shrink()
                    : Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: statusColor.withValues(alpha: 0.13),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 9,
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.cloud_done_outlined,
                                size: 18,
                                color: statusColor,
                              ),
                              SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Response saved for review',
                                  style: TextStyle(
                                    color: AppColors.text,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
          ),
          if (_status == ScanFeedbackStatus.incorrect &&
              _correctedLabel != null) ...[
            SizedBox(height: 8),
            Text(
              'Your suggested variety: $_correctedLabel',
              style: TextStyle(
                color: AppColors.gold,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
          if (canRespond) ...[
            SizedBox(height: 16),
            Row(
              children: [
                _responseAction(
                  ScanFeedbackStatus.correct,
                  Icons.thumb_up_alt_outlined,
                  'Yes, correct',
                ),
                SizedBox(width: 10),
                _responseAction(
                  ScanFeedbackStatus.incorrect,
                  Icons.thumb_down_alt_outlined,
                  'Not correct',
                ),
              ],
            ),
            Center(
              child: TextButton.icon(
                onPressed:
                    _isSaving
                        ? null
                        : () => _requestStatus(ScanFeedbackStatus.unsure),
                icon: Icon(Icons.help_outline, size: 17),
                label: Text('I am not sure'),
                style: TextButton.styleFrom(foregroundColor: AppColors.muted),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _responseAction(
    ScanFeedbackStatus status,
    IconData icon,
    String label,
  ) {
    final color = _scanStatusColor(status);
    final isSelected = _status == status;
    return Expanded(
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          color:
              isSelected
                  ? color.withValues(alpha: 0.2)
                  : AppColors.cardAlt.withValues(alpha: 0.38),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? color : AppColors.border.withValues(alpha: 0.8),
          ),
        ),
        child: OutlinedButton.icon(
          onPressed: _isSaving ? null : () => _requestStatus(status),
          icon: Icon(icon, size: 18),
          label: Text(label, textAlign: TextAlign.center),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(50),
            foregroundColor: isSelected ? color : AppColors.text,
            side: BorderSide.none,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(13),
            ),
            textStyle: TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
          ),
        ),
      ),
    );
  }
}

class _CorrectionOption extends StatelessWidget {
  const _CorrectionOption({
    required this.icon,
    required this.label,
    required this.onTap,
    this.iconColor,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Ink(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            decoration: BoxDecoration(
              color: AppColors.cardAlt.withValues(alpha: 0.52),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: AppColors.border.withValues(alpha: 0.76),
              ),
            ),
            child: Row(
              children: [
                Icon(icon, color: iconColor ?? AppColors.freshGreen),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      color: AppColors.text,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Icon(Icons.chevron_right, color: AppColors.muted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ResultHero extends StatelessWidget {
  const _ResultHero({
    required this.imageBytes,
    required this.result,
    required this.confidenceColor,
    required this.needsReview,
    required this.isHistoryView,
  });

  final Uint8List? imageBytes;
  final ScanResult result;
  final Color confidenceColor;
  final bool needsReview;
  final bool isHistoryView;

  @override
  Widget build(BuildContext context) {
    final geminiSelectedThisVariety = _isGeminiSelected(result);
    final badgeColor = isHistoryView ? AppColors.mint : confidenceColor;
    final badgeLabel =
        isHistoryView
            ? 'Saved scan'
            : geminiSelectedThisVariety
            ? 'Gemini-assisted match'
            : needsReview
            ? 'Review suggested'
            : 'Model prediction';
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: SizedBox(
        height: 250,
        child: Stack(
          fit: StackFit.expand,
          children: [
            imageBytes != null
                ? Image.memory(imageBytes!, fit: BoxFit.cover)
                : BananaArt(
                  height: 250,
                  label: result.variety.name,
                  accent: result.variety.color,
                ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.10),
                    Colors.black.withValues(alpha: 0.06),
                    Colors.black.withValues(alpha: 0.80),
                  ],
                  stops: [0.0, 0.42, 1.0],
                ),
              ),
            ),
            Positioned(
              top: 14,
              left: 14,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.68),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: badgeColor.withValues(alpha: 0.8)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isHistoryView
                          ? Icons.history
                          : geminiSelectedThisVariety
                          ? Icons.auto_awesome
                          : needsReview
                          ? Icons.info_outline
                          : Icons.auto_awesome,
                      color: badgeColor,
                      size: 16,
                    ),
                    SizedBox(width: 6),
                    Text(
                      badgeLabel,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              left: 16,
              right: 112,
              bottom: 18,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    geminiSelectedThisVariety
                        ? 'Gemini second opinion'
                        : needsReview
                        ? 'Possible match'
                        : 'Identified variety',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.82),
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: 3),
                  Text(
                    result.variety.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 21,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  Text(
                    result.variety.scientificName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.82),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              right: 14,
              bottom: 14,
              child: _HeroScoreRing(
                score: result.confidence,
                color: confidenceColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroScoreRing extends StatelessWidget {
  const _HeroScoreRing({required this.score, required this.color});

  final int score;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 84,
      height: 84,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.black.withValues(alpha: 0.34),
        border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox.expand(
            child: CircularProgressIndicator(
              value: score / 100,
              strokeWidth: 6,
              strokeCap: StrokeCap.round,
              backgroundColor: Colors.white.withValues(alpha: 0.20),
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '$score%',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  height: 1,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'match',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.78),
                  fontSize: 9,
                  letterSpacing: 0.4,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ConfidencePanel extends StatelessWidget {
  const _ConfidencePanel({
    required this.result,
    required this.color,
    required this.needsReview,
    required this.hasNarrowLead,
    required this.alternatives,
    required this.showAlternatives,
  });

  final ScanResult result;
  final Color color;
  final bool needsReview;

  /// A small gap between the top two scores makes the winner a coin toss, even
  /// when the score itself looks confident.
  final bool hasNarrowLead;
  final List<PredictionAlternative> alternatives;
  final bool showAlternatives;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 4,
                height: 42,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'On-device model',
                      style: TextStyle(
                        color: AppColors.text,
                        fontWeight: FontWeight.w900,
                        fontSize: 14.5,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      needsReview
                          ? 'Review suggested for this match'
                          : 'Model favored this match',
                      style: TextStyle(color: AppColors.muted, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 11),
          Text(
            'Score for ${result.variety.name}; not Gemini confidence or overall model accuracy.',
            style: TextStyle(color: AppColors.muted, height: 1.35),
          ),
          if (showAlternatives &&
              (needsReview || hasNarrowLead) &&
              alternatives.isNotEmpty) ...[
            SizedBox(height: 12),
            Divider(height: 1, color: AppColors.border),
            SizedBox(height: 9),
            Text(
              hasNarrowLead
                  ? 'Too close to call — other matches'
                  : 'Other ResNet50 matches',
              style: TextStyle(color: AppColors.muted, fontSize: 12),
            ),
            SizedBox(height: 5),
            ...alternatives.map(
              (alternative) => Padding(
                padding: const EdgeInsets.only(top: 7),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            alternative.name,
                            style: TextStyle(
                              color: AppColors.text,
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        Text(
                          '${alternative.score}%',
                          style: TextStyle(
                            color: AppColors.muted,
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 5),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: alternative.score / 100,
                        minHeight: 7,
                        backgroundColor: AppColors.background,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          AppColors.gold.withValues(alpha: 0.75),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Looks up the guide entry for a model label, so the comparison can quote the
/// physical features instead of inventing them.
/// Matches a Gemini label ("Shaba") against a model label ("Pisang Shaba") without
/// pretending to be a fuzzy matcher.
bool _sameVariety(String a, String b) {
  String tidy(String value) =>
      value.toLowerCase().replaceAll('pisang', '').replaceAll(RegExp(r'[^a-z]'), '');
  final left = tidy(a);
  final right = tidy(b);
  if (left.isEmpty || right.isEmpty) return false;
  return left == right || left.contains(right) || right.contains(left);
}

BananaVariety? _varietyNamed(String label) {
  for (final variety in bananaVarieties) {
    if (variety.name == label) return variety;
  }
  return null;
}

/// Shown when the top two scores are within a few points of each other.
///
/// The point of the app is not to be believed; it is to narrow the field and say what to
/// look at. Two candidates three points apart is an ambiguous photo, and pretending
/// otherwise is how an identification app helps a seller, not a buyer.
///
/// Each candidate carries the guide's own photo and physical description, so the reader
/// can hold the fruit next to a known-good example — something a search engine cannot do
/// at a market stall with no signal.
class _DistinguishingCard extends StatelessWidget {
  const _DistinguishingCard({required this.result});

  final ScanResult result;

  @override
  Widget build(BuildContext context) {
    final runnerUp = result.runnerUp;
    final other = runnerUp == null ? null : _varietyNamed(runnerUp.name);
    if (runnerUp == null || other == null) return const SizedBox.shrink();

    final gap = result.confidence - runnerUp.score;
    final closeCall = result.hasNarrowLead;

    // Gemini's suggestion sometimes matches the runner-up. That is worth saying out
    // loud: two independent sources disagreeing with the top line is the strongest
    // reason to compare the fruit instead of trusting the percentage.
    final geminiSaid = result.geminiInsight?.suggestedVariety?.trim();
    final geminiBacksRunnerUp =
        geminiSaid != null &&
        geminiSaid.isNotEmpty &&
        _sameVariety(geminiSaid, runnerUp.name);

    return AppCard(
      color: AppColors.cardAlt,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.compare_arrows_rounded,
                color: AppColors.gold,
                size: 20,
              ),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Check the fruit, not the app',
                  style: TextStyle(
                    color: AppColors.text,
                    fontWeight: FontWeight.w900,
                    fontSize: 14.5,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 7),
          Text(
            closeCall
                ? 'The top two matches differ by only $gap points, so this photo '
                      'is ambiguous. Hold your banana next to each photo and compare:'
                : 'The best match is only ${result.confidence}%, which is too low to '
                      'call. Hold your banana next to each photo and compare:',
            style: TextStyle(color: AppColors.muted, height: 1.4),
          ),
          if (geminiBacksRunnerUp) ...[
            SizedBox(height: 9),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.auto_awesome, color: AppColors.gold, size: 15),
                SizedBox(width: 7),
                Expanded(
                  child: Text(
                    'Gemini\'s second opinion also suggested ${runnerUp.name}.',
                    style: TextStyle(
                      color: AppColors.gold,
                      fontSize: 11.5,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ],
          SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _CandidateColumn(
                  variety: result.variety,
                  score: result.confidence,
                  color: AppColors.freshGreen,
                  tag: 'FIRST CHOICE',
                ),
              ),
              SizedBox(width: 10),
              Expanded(
                child: _CandidateColumn(
                  variety: other,
                  score: runnerUp.score,
                  color: AppColors.gold,
                  tag: 'CLOSE SECOND',
                ),
              ),
            ],
          ),
          SizedBox(height: 14),
          Text(
            'BananaID compares photos of six varieties on this device. It cannot '
            'judge taste, place of origin or price, so treat the result as one '
            'input rather than proof.',
            style: TextStyle(color: AppColors.muted, fontSize: 11.5, height: 1.4),
          ),
        ],
      ),
    );
  }
}

class _CandidateColumn extends StatelessWidget {
  const _CandidateColumn({
    required this.variety,
    required this.score,
    required this.color,
    required this.tag,
  });

  final BananaVariety variety;
  final int score;
  final Color color;
  final String tag;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: AspectRatio(
            aspectRatio: 4 / 5,
            child: Stack(
              fit: StackFit.expand,
              children: [
                // cacheWidth keeps the decode small: the bundled photos are 3 MB each,
                // and two full-size decodes would cost more than the inference did.
                Image.asset(
                  variety.imageAsset,
                  fit: BoxFit.cover,
                  cacheWidth: 420,
                ),
                Positioned(
                  left: 8,
                  top: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      tag,
                      style: TextStyle(
                        color: AppColors.background,
                        fontSize: 8.5,
                        letterSpacing: 0.5,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                variety.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: AppColors.text,
                  fontWeight: FontWeight.w900,
                  fontSize: 12.5,
                ),
              ),
            ),
            SizedBox(width: 4),
            Text(
              '$score%',
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w900,
                fontSize: 12,
              ),
            ),
          ],
        ),
        SizedBox(height: 5),
        Text(
          variety.visualFeatures,
          style: TextStyle(color: AppColors.text, fontSize: 11.5, height: 1.4),
        ),
        SizedBox(height: 4),
        Text(
          variety.length,
          style: TextStyle(color: AppColors.muted, fontSize: 10.5),
        ),
      ],
    );
  }
}

class _PhotoRecoveryCard extends StatelessWidget {
  const _PhotoRecoveryCard({
    required this.hasModelGeminiDisagreement,
    required this.onTryAgain,
  });

  final bool hasModelGeminiDisagreement;
  final VoidCallback onTryAgain;

  @override
  Widget build(BuildContext context) {
    final headline =
        hasModelGeminiDisagreement
            ? 'A clearer photo can help compare the suggestions'
            : 'A clearer photo may improve this match';
    final detail =
        hasModelGeminiDisagreement
            ? 'The on-device model and Gemini suggest different varieties. Try one well-lit image to compare again.'
            : 'This score is tentative. Try a close, well-lit photo with the banana filling most of the frame.';

    return AppCard(
      color: AppColors.cardAlt,
      padding: const EdgeInsets.all(15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.gold.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(Icons.photo_camera_outlined, color: AppColors.gold),
              ),
              SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      headline,
                      style: TextStyle(
                        color: AppColors.text,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    SizedBox(height: 5),
                    Text(
                      detail,
                      style: TextStyle(color: AppColors.muted, height: 1.35),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 14),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: const [
              _PhotoTipPill(icon: Icons.wb_sunny_outlined, label: 'Good light'),
              _PhotoTipPill(
                icon: Icons.center_focus_strong,
                label: 'Fill frame',
              ),
              _PhotoTipPill(
                icon: Icons.filter_none_outlined,
                label: 'Plain background',
              ),
            ],
          ),
          SizedBox(height: 14),
          FilledButton.icon(
            onPressed: onTryAgain,
            icon: Icon(Icons.refresh_rounded),
            label: Text('Try another photo'),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(50),
              backgroundColor: AppColors.gold,
              foregroundColor: AppColors.background,
              textStyle: TextStyle(fontWeight: FontWeight.w900),
            ),
          ),
        ],
      ),
    );
  }
}

class _PhotoTipPill extends StatelessWidget {
  const _PhotoTipPill({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
      decoration: BoxDecoration(
        color: AppColors.background.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: AppColors.mint),
          SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: AppColors.text,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _TopPredictionsPanel extends StatelessWidget {
  const _TopPredictionsPanel({required this.result});

  final ScanResult result;

  @override
  Widget build(BuildContext context) {
    final candidates = <PredictionAlternative>[
      PredictionAlternative(
        name: result.variety.name,
        score: result.confidence,
      ),
      ...result.alternatives,
    ]..sort((first, second) => second.score.compareTo(first.score));
    final topThree = candidates.take(3).toList(growable: false);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.leaderboard_outlined, color: AppColors.gold),
              SizedBox(width: 9),
              Expanded(
                child: Text(
                  result.hasCompleteTopThree
                      ? 'Top 3 model outputs'
                      : 'Top banana matches',
                  style: TextStyle(
                    color: AppColors.text,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 4),
          Text(
            result.hasCompleteTopThree
                ? 'Model scores for this image, not a guarantee of accuracy.'
                : 'This older scan did not retain the non-banana score.',
            style: TextStyle(color: AppColors.muted, height: 1.3),
          ),
          SizedBox(height: 12),
          ...topThree.indexed.map((entry) {
            final rank = entry.$1 + 1;
            final candidate = entry.$2;
            final color = switch (rank) {
              1 => AppColors.freshGreen,
              2 => AppColors.gold,
              _ => AppColors.blue,
            };
            return Padding(
              padding: EdgeInsets.only(top: rank == 1 ? 0 : 11),
              child: Column(
                children: [
                  Row(
                    children: [
                      SizedBox(
                        width: 28,
                        child: Text(
                          '#$rank',
                          style: TextStyle(
                            color: color,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          candidate.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: AppColors.text,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      SizedBox(width: 8),
                      Text(
                        '${candidate.score}%',
                        style: TextStyle(
                          color: color,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 6),
                  LinearProgressIndicator(
                    value: candidate.score / 100,
                    minHeight: 6,
                    borderRadius: BorderRadius.circular(8),
                    backgroundColor: AppColors.background,
                    valueColor: AlwaysStoppedAnimation<Color>(color),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _UnsupportedVarietyNotice extends StatelessWidget {
  const _UnsupportedVarietyNotice();

  @override
  Widget build(BuildContext context) {
    return AppCard(
      color: AppColors.cardAlt,
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: AppColors.gold.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              Icons.warning_amber_rounded,
              color: AppColors.gold,
              size: 19,
            ),
          ),
          SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Variety not confirmed',
                  style: TextStyle(
                    color: AppColors.gold,
                    fontWeight: FontWeight.w900,
                    fontSize: 14,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Gemini could not confirm this variety. It may be outside BananaID’s five types, or the photo may be unclear.',
                  style: TextStyle(
                    color: AppColors.text,
                    fontSize: 12.5,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ResultPageSurface extends StatelessWidget {
  const _ResultPageSurface({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);

    return MediaQuery(
      data: mediaQuery.copyWith(textScaler: TextScaler.noScaling),
      child: DefaultTextStyle(
        style: TextStyle(
          color: AppColors.text,
          fontSize: 14,
          decoration: TextDecoration.none,
        ),
        child: child,
      ),
    );
  }
}

class _ScreenHeader extends StatelessWidget {
  const _ScreenHeader({
    this.title = 'Identification Result',
    this.subtitle = 'AI analysis complete',
    this.showBackButton = false,
    this.onShare,
    this.onDelete,
  });

  final String title;
  final String subtitle;
  final bool showBackButton;
  final VoidCallback? onShare;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        if (showBackButton) ...[
          _GlassIconButton(
            icon: Icons.arrow_back,
            tooltip: 'Back',
            onPressed: () => Navigator.of(context).pop(),
          ),
          SizedBox(width: 10),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: AppColors.text,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                ),
              ),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: AppColors.mint, fontSize: 13),
              ),
            ],
          ),
        ),
        if (onShare != null)
          _GlassIconButton(
            icon: Icons.share,
            tooltip: 'Share result',
            onPressed: onShare!,
          ),
        if (onDelete != null) ...[
          SizedBox(width: 8),
          _GlassIconButton(
            icon: Icons.delete_outline,
            tooltip: 'Delete saved scan',
            onPressed: onDelete!,
          ),
        ],
      ],
    );
  }
}

class _NoResultView extends StatelessWidget {
  const _NoResultView();

  @override
  Widget build(BuildContext context) {
    return _ResultPageSurface(
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
          children: [
            _ScreenHeader(),
            SizedBox(height: 18),
            AppCard(
              padding: const EdgeInsets.all(22),
              child: Column(
                children: [
                  Container(
                    width: 74,
                    height: 74,
                    decoration: BoxDecoration(
                      color: AppColors.gold.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Icon(
                      Icons.image_search,
                      color: AppColors.gold,
                      size: 36,
                    ),
                  ),
                  SizedBox(height: 16),
                  Text(
                    'No scan result yet',
                    style: TextStyle(
                      color: AppColors.text,
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Go to Scan, choose a camera or gallery image, then identify the banana variety.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.muted, height: 1.45),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GlassIconButton extends StatelessWidget {
  const _GlassIconButton({
    required this.icon,
    required this.onPressed,
    this.tooltip,
  });

  final IconData icon;
  final VoidCallback onPressed;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: AppColors.card.withValues(alpha: 0.18),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.glassBorder),
          ),
          child: IconButton(
            tooltip: tooltip,
            onPressed: onPressed,
            icon: Icon(icon, color: AppColors.text, size: 20),
            splashRadius: 20,
          ),
        ),
      ),
    );
  }
}

String _scanStatusLabel(ScanFeedbackStatus status) => switch (status) {
  ScanFeedbackStatus.unanswered => 'No response',
  ScanFeedbackStatus.correct => 'Correct',
  ScanFeedbackStatus.incorrect => 'Incorrect',
  ScanFeedbackStatus.unsure => 'Not sure',
};

Color _scanStatusColor(ScanFeedbackStatus status) => switch (status) {
  ScanFeedbackStatus.unanswered => AppColors.gold,
  ScanFeedbackStatus.correct => AppColors.freshGreen,
  ScanFeedbackStatus.incorrect => AppColors.danger,
  ScanFeedbackStatus.unsure => AppColors.muted,
};

IconData _scanStatusIcon(ScanFeedbackStatus status) => switch (status) {
  ScanFeedbackStatus.unanswered => Icons.help_outline,
  ScanFeedbackStatus.correct => Icons.check_circle_outline,
  ScanFeedbackStatus.incorrect => Icons.cancel_outlined,
  ScanFeedbackStatus.unsure => Icons.more_horiz,
};

bool _isGeminiSelected(ScanResult result) {
  final geminiLabel = result.geminiInsight?.suggestedVariety;
  final modelLabel = result.modelPredictionLabel;
  if (geminiLabel == null || modelLabel == null) return false;
  return _normalizeSpeciesLabel(geminiLabel) ==
          _normalizeSpeciesLabel(result.variety.name) &&
      _normalizeSpeciesLabel(modelLabel) !=
          _normalizeSpeciesLabel(result.variety.name);
}

String _normalizeSpeciesLabel(String value) => value
    .toLowerCase()
    .replaceAll('pisang', '')
    .replaceAll(RegExp(r'[^a-z0-9]'), '');

bool _isUnsupportedGeminiSuggestion(String? suggestion) {
  if (suggestion == null || suggestion.trim().isEmpty) return false;

  return const {'otherbananaunsupported', 'unabletoconfirm'}.contains(
    _normalizeSpeciesLabel(suggestion),
  );
}
