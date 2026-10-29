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
                alternatives: result.alternatives,
                showAlternatives: !isHistoryView,
              ),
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
              SectionTitle(title: 'Variety Guide'),
              Padding(
                padding: const EdgeInsets.only(left: 2, bottom: 10),
                child: Text(
                  'Typical reference traits. Size and ripeness are not measured from your photo.',
                  style: TextStyle(color: AppColors.muted, height: 1.35),
                ),
              ),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: NeverScrollableScrollPhysics(),
                crossAxisSpacing: 14,
                mainAxisSpacing: 14,
                childAspectRatio: 1.4,
                children: [
                  _TraitCard(
                    icon: Icons.straighten,
                    title: 'Typical length',
                    value: _typicalLength(result.variety.length),
                  ),
                  _TraitCard(
                    icon: Icons.palette_outlined,
                    title: 'Category',
                    value: result.variety.category,
                  ),
                  _TraitCard(
                    icon: Icons.restaurant_outlined,
                    title: 'Best use',
                    value: result.variety.commonUses.first,
                  ),
                  _TraitCard(
                    icon: Icons.wb_sunny_outlined,
                    title: 'Ripe cue',
                    value: result.variety.ripenessSummary,
                  ),
                ],
              ),
              SectionTitle(title: 'Actions'),
              if (!isHistoryView) ...[
                OutlinedButton.icon(
                  onPressed: onScanAgain,
                  icon: Icon(Icons.camera_alt),
                  label: Text('Scan Another Image'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(54),
                    foregroundColor: AppColors.gold,
                    backgroundColor: AppColors.cardAlt.withValues(alpha: 0.20),
                    side: BorderSide(color: AppColors.glassBorder),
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
                icon: Icon(Icons.menu_book_outlined),
                label: Text('Explore Variety Details'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(54),
                  foregroundColor: AppColors.text,
                  backgroundColor: AppColors.cardAlt.withValues(alpha: 0.20),
                  side: BorderSide(color: AppColors.glassBorder),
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
              Text(
                '$source photo',
                style: TextStyle(
                  color: AppColors.muted,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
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
    return showDialog<String>(
      context: context,
      builder:
          (dialogContext) => AlertDialog(
            backgroundColor: AppColors.card,
            title: Text(
              'What should the result be?',
              style: TextStyle(color: AppColors.text),
            ),
            content: SizedBox(
              width: double.maxFinite,
              child: ListView(
                shrinkWrap: true,
                children: [
                  Text(
                    'Choose the label you believe is correct. It will be saved on this device for review.',
                    style: TextStyle(color: AppColors.muted, height: 1.35),
                  ),
                  SizedBox(height: 8),
                  ...bananaVarieties
                      .where(
                        (variety) => variety.name != widget.result.variety.name,
                      )
                      .map(
                        (variety) => ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            variety.name,
                            style: TextStyle(color: AppColors.text),
                          ),
                          onTap:
                              () =>
                                  Navigator.of(dialogContext).pop(variety.name),
                        ),
                      ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      Icons.block_outlined,
                      color: AppColors.danger,
                    ),
                    title: Text(
                      'Non-banana',
                      style: TextStyle(color: AppColors.text),
                    ),
                    onTap: () => Navigator.of(dialogContext).pop('Non-banana'),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: Text('Cancel'),
              ),
            ],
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
                ? 'Correction saved on this device for later review.'
                : 'Your response for this scan was saved on this device.',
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
              Icon(_scanStatusIcon(_status), color: statusColor),
              SizedBox(width: 9),
              Expanded(
                child: Text(
                  'Was this identification correct?',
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
                ? 'Tell us whether the prediction looks right. If it is wrong, choose the label you believe is correct.'
                : 'Saved response: ${_scanStatusLabel(_status)}. This is stored for review and does not retrain the model.',
            style: TextStyle(color: AppColors.muted, height: 1.35),
          ),
          if (_status == ScanFeedbackStatus.incorrect &&
              _correctedLabel != null) ...[
            SizedBox(height: 8),
            Text(
              'Suggested label: $_correctedLabel',
              style: TextStyle(
                color: AppColors.gold,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
          if (canRespond) ...[
            SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _statusChoice(
                  ScanFeedbackStatus.correct,
                  Icons.check,
                  'Correct',
                ),
                _statusChoice(
                  ScanFeedbackStatus.incorrect,
                  Icons.close,
                  'Incorrect',
                ),
                _statusChoice(
                  ScanFeedbackStatus.unsure,
                  Icons.help_outline,
                  'Not sure',
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _statusChoice(ScanFeedbackStatus status, IconData icon, String label) {
    return ChoiceChip(
      selected: _status == status,
      onSelected: _isSaving ? null : (_) => _requestStatus(status),
      avatar: Icon(icon, size: 16),
      label: Text(label),
      selectedColor: _scanStatusColor(status).withValues(alpha: 0.22),
      labelStyle: TextStyle(color: AppColors.text, fontWeight: FontWeight.w700),
      side: BorderSide(
        color: _status == status ? _scanStatusColor(status) : AppColors.border,
      ),
      showCheckmark: false,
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
    final badgeColor = isHistoryView ? AppColors.mint : confidenceColor;
    final badgeLabel =
        isHistoryView
            ? 'Saved scan'
            : needsReview
            ? 'Review suggested'
            : 'Model prediction';
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: SizedBox(
        height: 220,
        child: Stack(
          fit: StackFit.expand,
          children: [
            imageBytes != null
                ? Image.memory(imageBytes!, fit: BoxFit.cover)
                : BananaArt(
                  height: 220,
                  label: result.variety.name,
                  accent: result.variety.color,
                ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.08),
                    Colors.black.withValues(alpha: 0.66),
                  ],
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
              right: 16,
              bottom: 15,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    needsReview ? 'Possible match' : 'Identified variety',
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
          ],
        ),
      ),
    );
  }
}

class _ConfidencePanel extends StatelessWidget {
  const _ConfidencePanel({
    required this.result,
    required this.color,
    required this.needsReview,
    required this.alternatives,
    required this.showAlternatives,
  });

  final ScanResult result;
  final Color color;
  final bool needsReview;
  final List<PredictionAlternative> alternatives;
  final bool showAlternatives;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.insights_outlined, color: color),
              SizedBox(width: 9),
              Expanded(
                child: Text(
                  needsReview ? 'Review recommended' : 'Model score',
                  style: TextStyle(
                    color: AppColors.text,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              Text(
                '${result.confidence}%',
                style: TextStyle(color: color, fontWeight: FontWeight.w900),
              ),
            ],
          ),
          SizedBox(height: 12),
          LinearProgressIndicator(
            value: result.confidence / 100,
            minHeight: 8,
            borderRadius: BorderRadius.circular(8),
            backgroundColor: AppColors.background,
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
          SizedBox(height: 10),
          Text(
            needsReview
                ? 'This is the model score for its top class, not a measure of overall accuracy. Treat this as tentative and try a clear, close-up photo.'
                : 'The model favored this variety. Its score is not a guarantee that the identification is correct.',
            style: TextStyle(color: AppColors.muted, height: 1.35),
          ),
          if (showAlternatives && needsReview && alternatives.isNotEmpty) ...[
            SizedBox(height: 14),
            Divider(height: 1, color: AppColors.border),
            SizedBox(height: 12),
            Text(
              'Other possible matches',
              style: TextStyle(
                color: AppColors.text,
                fontWeight: FontWeight.w900,
              ),
            ),
            SizedBox(height: 3),
            Text(
              'Next-highest model scores, not confirmed identifications.',
              style: TextStyle(color: AppColors.muted, fontSize: 12),
            ),
            SizedBox(height: 8),
            ...alternatives.map(
              (alternative) => Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        alternative.name,
                        style: TextStyle(
                          color: AppColors.text,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Text(
                      '${alternative.score}%',
                      style: TextStyle(
                        color: AppColors.muted,
                        fontWeight: FontWeight.w800,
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
          fontFamily: 'Roboto',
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

class _TraitCard extends StatelessWidget {
  const _TraitCard({
    required this.icon,
    required this.title,
    required this.value,
  });

  final IconData icon;
  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.gold, size: 20),
          SizedBox(height: 7),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: AppColors.muted, fontSize: 12),
          ),
          SizedBox(height: 3),
          Text(
            value,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: AppColors.text,
              fontSize: 13,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}
