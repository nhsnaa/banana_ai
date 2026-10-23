import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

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
    this.onConfirmationChanged,
    this.isHistoryView = false,
  });

  final Uint8List? imageBytes;
  final String? source;
  final ScanResult? result;
  final VoidCallback? onScanAgain;
  final Future<void> Function(bool confirmed)? onConfirmationChanged;
  final bool isHistoryView;

  @override
  Widget build(BuildContext context) {
    final result = this.result;
    if (result == null) {
      return const _NoResultView();
    }

    final subtitle = source != null
        ? 'Identification from $source image'
        : 'AI analysis complete';
    final needsReview = result.confidence < 70;
    final confidenceColor = needsReview ? AppColors.gold : AppColors.freshGreen;

    return Scaffold(
      body: _ResultPageSurface(
        child: SafeArea(
          child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
        children: [
          _ScreenHeader(
            showBackButton: isHistoryView,
            showActions: !isHistoryView,
            onShare: () => _shareResult(context, result),
          ),
          const SizedBox(height: 14),
          _ResultHero(
            imageBytes: imageBytes,
            result: result,
            confidenceColor: confidenceColor,
            needsReview: needsReview,
          ),
          Padding(
            padding: const EdgeInsets.only(top: 2, bottom: 12),
            child: Text(
              subtitle,
              style: const TextStyle(
                color: AppColors.muted,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (!isHistoryView && result.scanResultId != null)
            const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: _AutoSavedNotice(),
            ),
          _ResultSummary(
            result: result,
            source: source ?? 'Scan',
            needsReview: needsReview,
          ),
          if (needsReview) ...[
            const SectionTitle(title: 'Review Recommended'),
            const _LowConfidenceNotice(),
          ],
          _ConfidencePanel(
            result: result,
            color: confidenceColor,
            needsReview: needsReview,
          ),
          const SectionTitle(title: 'Confirm Result'),
          _ConfirmationCard(
            result: result,
            onConfirmationChanged: onConfirmationChanged,
          ),
          const SectionTitle(title: 'At a Glance'),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: 1.12,
            children: [
              _TraitCard(
                icon: Icons.straighten,
                title: 'Size',
                value: result.variety.length.replaceFirst('Typical ', ''),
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
          const SectionTitle(title: 'About This Result'),
          _ResultNote(needsReview: needsReview),
          const SectionTitle(title: 'Actions'),
          if (!isHistoryView) ...[
            OutlinedButton.icon(
            onPressed: onScanAgain,
            icon: const Icon(Icons.camera_alt),
            label: const Text('Scan Another Image'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(54),
              foregroundColor: AppColors.gold,
              backgroundColor: AppColors.cardAlt.withValues(alpha: 0.20),
              side: const BorderSide(color: AppColors.glassBorder),
            ),
            ),
            const SizedBox(height: 10),
          ],
          OutlinedButton.icon(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => VarietyDetailScreen(variety: result.variety),
                ),
              );
            },
            icon: const Icon(Icons.menu_book_outlined),
            label: const Text('Explore Variety Details'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(54),
              foregroundColor: AppColors.text,
              backgroundColor: AppColors.cardAlt.withValues(alpha: 0.20),
              side: const BorderSide(color: AppColors.glassBorder),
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
Confidence: ${result.confidence}%
Category: ${result.variety.category}
Typical size: ${result.variety.length.replaceFirst('Typical ', '')}
Best use: ${result.variety.commonUses.first}

This result is an AI prediction from a submitted image.''';

    try {
      await Share.share(text, subject: 'BananaID identification result');
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to open sharing options. Please try again.'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }
}

class _AutoSavedNotice extends StatelessWidget {
  const _AutoSavedNotice();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: const [
        Icon(Icons.history, color: AppColors.mint, size: 16),
        SizedBox(width: 7),
        Text(
          'Saved automatically to History',
          style: TextStyle(
            color: AppColors.mint,
            fontSize: 13,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

class _ConfirmationCard extends StatefulWidget {
  const _ConfirmationCard({
    required this.result,
    this.onConfirmationChanged,
  });

  final ScanResult result;
  final Future<void> Function(bool confirmed)? onConfirmationChanged;

  @override
  State<_ConfirmationCard> createState() => _ConfirmationCardState();
}

class _ConfirmationCardState extends State<_ConfirmationCard> {
  late bool _isConfirmed;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _isConfirmed = widget.result.userConfirmed;
  }

  Future<void> _setConfirmation(bool confirmed) async {
    if (widget.onConfirmationChanged == null || _isSaving) return;
    setState(() => _isSaving = true);
    try {
      await widget.onConfirmationChanged!(confirmed);
      if (!mounted) return;
      setState(() => _isConfirmed = confirmed);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            confirmed
                ? 'Thanks. This result was marked as confirmed.'
                : 'Marked as not confirmed. You can scan again with a clearer image.',
          ),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.cardAlt,
        ),
      );
    } catch (error) {
      debugPrint('Unable to update result confirmation: $error');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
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
    final canConfirm = widget.onConfirmationChanged != null && widget.result.scanResultId != null;
    return AppCard(
      color: _isConfirmed ? AppColors.cardAlt : AppColors.card,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                _isConfirmed ? Icons.verified_outlined : Icons.help_outline,
                color: _isConfirmed ? AppColors.freshGreen : AppColors.gold,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  _isConfirmed ? 'Result confirmed' : 'Does this look correct?',
                  style: const TextStyle(color: AppColors.text, fontWeight: FontWeight.w900),
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          Text(
            _isConfirmed
                ? 'Your confirmation is saved with this scan.'
                : canConfirm
                    ? 'Your response helps evaluate the identification model.'
                    : 'This saved scan has not been confirmed yet.',
            style: const TextStyle(color: AppColors.muted, height: 1.35),
          ),
          if (canConfirm) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _isSaving ? null : () => _setConfirmation(false),
                    icon: const Icon(Icons.help_outline),
                    label: const Text('Not sure'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.gold,
                      side: const BorderSide(color: AppColors.border),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _isSaving ? null : () => _setConfirmation(true),
                    icon: _isSaving
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.background,
                            ),
                          )
                        : const Icon(Icons.check),
                    label: const Text('Correct'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.freshGreen,
                      foregroundColor: AppColors.background,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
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
  });

  final Uint8List? imageBytes;
  final ScanResult result;
  final Color confidenceColor;
  final bool needsReview;

  @override
  Widget build(BuildContext context) {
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
              child: _Pill(
                icon: needsReview ? Icons.info_outline : Icons.auto_awesome,
                label: needsReview ? 'Review result' : 'AI identified',
                color: confidenceColor,
              ),
            ),
            Positioned(
              left: 16,
              bottom: 17,
              child: Text(
                needsReview ? 'Needs another look' : 'Visual match found',
                style: const TextStyle(
                  color: AppColors.text,
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            Positioned(
              right: 16,
              bottom: 14,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.48),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: confidenceColor, width: 2),
                ),
                child: Text(
                  '${result.confidence}%',
                  style: TextStyle(
                    color: confidenceColor,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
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
  });

  final ScanResult result;
  final Color color;
  final bool needsReview;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.insights_outlined, color: color),
              const SizedBox(width: 9),
              const Expanded(
                child: Text(
                  'Prediction confidence',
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
          const SizedBox(height: 12),
          LinearProgressIndicator(
            value: result.confidence / 100,
            minHeight: 8,
            borderRadius: BorderRadius.circular(8),
            backgroundColor: AppColors.background,
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
          const SizedBox(height: 10),
          Text(
            needsReview
                ? 'Below 70%. Take another clear photo before relying on this result.'
                : 'A useful visual match was found from the submitted image.',
            style: const TextStyle(color: AppColors.muted, height: 1.35),
          ),
        ],
      ),
    );
  }
}

class _ResultNote extends StatelessWidget {
  const _ResultNote({required this.needsReview});

  final bool needsReview;

  @override
  Widget build(BuildContext context) {
    final color = needsReview ? AppColors.gold : AppColors.freshGreen;
    final icon = needsReview ? Icons.tips_and_updates_outlined : Icons.verified_outlined;
    final title = needsReview ? 'Use this as a guide' : 'Result ready to explore';
    final text = needsReview
        ? 'Lighting, ripeness, and background can affect the prediction. A second photo can help confirm it.'
        : 'This prediction uses visible fruit colour, shape, and texture from the submitted image.';

    return AppCard(
      color: AppColors.cardAlt,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 23),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.text,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(text, style: const TextStyle(color: AppColors.muted, height: 1.35)),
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
        style: const TextStyle(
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
    this.showBackButton = false,
    this.showActions = true,
    this.onShare,
  });

  final bool showBackButton;
  final bool showActions;
  final VoidCallback? onShare;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        if (showBackButton) ...[
          _GlassIconButton(
            icon: Icons.arrow_back,
            onPressed: () => Navigator.of(context).pop(),
          ),
          const SizedBox(width: 10),
        ],
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Identification Result',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: AppColors.text,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                ),
              ),
              Text(
                'AI analysis complete',
                style: TextStyle(color: AppColors.mint, fontSize: 13),
              ),
            ],
          ),
        ),
        if (showActions && onShare != null) ...[
          _GlassIconButton(
            icon: Icons.share,
            onPressed: onShare!,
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
          const _ScreenHeader(),
          const SizedBox(height: 18),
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
                  child: const Icon(
                    Icons.image_search,
                    color: AppColors.gold,
                    size: 36,
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'No scan result yet',
                  style: TextStyle(
                    color: AppColors.text,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Go to Scan, choose a camera or gallery image, then identify the banana variety.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.muted,
                    height: 1.45,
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

class _ResultSummary extends StatelessWidget {
  const _ResultSummary({
    required this.result,
    required this.source,
    required this.needsReview,
  });

  final ScanResult result;
  final String source;
  final bool needsReview;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  color: result.variety.color.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.energy_savings_leaf,
                  color: result.variety.color,
                  size: 30,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      needsReview
                          ? 'Unable to identify confidently'
                          : 'Identified variety',
                      style: TextStyle(
                        color: needsReview ? AppColors.gold : AppColors.muted,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      needsReview
                          ? 'Possible match: ${result.variety.name}'
                          : result.variety.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.text,
                        fontSize: 19,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      result.variety.scientificName,
                      style: const TextStyle(color: AppColors.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _Pill(
                icon: Icons.image,
                label: source,
                color: AppColors.blue,
              ),
              const _Pill(
                icon: Icons.memory,
                label: 'MobileNetV2 TFLite',
                color: AppColors.gold,
              ),
              _Pill(
                icon: needsReview
                    ? Icons.warning_amber
                    : result.confidence >= 80
                        ? Icons.verified
                        : Icons.info_outline,
                label: needsReview
                    ? 'Possible match only'
                    : result.confidence >= 80
                        ? 'Strong match'
                        : 'Moderate confidence',
                color: needsReview ? AppColors.gold : AppColors.freshGreen,
              ),
            ],
          ),
        ],
      ),
     );
  }
}

class _LowConfidenceNotice extends StatelessWidget {
  const _LowConfidenceNotice();

  @override
  Widget build(BuildContext context) {
    return AppCard(
      color: AppColors.cardAlt,
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.warning_amber_rounded, color: AppColors.gold, size: 24),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              'This image could not be identified confidently. The variety below is only a possible match. Use a clear, well-lit photo with the banana filling most of the frame, then scan again.',
              style: TextStyle(color: AppColors.text, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}

class _GlassIconButton extends StatelessWidget {
  const _GlassIconButton({
    required this.icon,
    required this.onPressed,
  });

  final IconData icon;
  final VoidCallback onPressed;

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
            onPressed: onPressed,
            icon: Icon(icon, color: AppColors.text, size: 20),
            splashRadius: 20,
          ),
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({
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
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.22),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 16),
          const SizedBox(width: 6),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 130),
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ConfidenceRow extends StatelessWidget {
  const _ConfidenceRow({
    required this.name,
    required this.value,
    required this.color,
  });

  final String name;
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.circle, size: 10, color: color),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                name,
                style: const TextStyle(color: AppColors.text, fontWeight: FontWeight.w800),
              ),
            ),
            Text('$value%', style: TextStyle(color: color, fontWeight: FontWeight.w900)),
          ],
        ),
        const SizedBox(height: 8),
        LinearProgressIndicator(
          value: value / 100,
          minHeight: 8,
          borderRadius: BorderRadius.circular(8),
          backgroundColor: AppColors.background,
          valueColor: AlwaysStoppedAnimation<Color>(color),
        ),
      ],
    );
  }
}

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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.gold),
          const Spacer(),
          Text(title, style: const TextStyle(color: AppColors.muted)),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.text,
              fontSize: 14,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _InsightRow extends StatelessWidget {
  const _InsightRow({
    required this.icon,
    required this.title,
    required this.text,
    required this.color,
  });

  final IconData icon;
  final String title;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.text,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(text, style: const TextStyle(color: AppColors.muted)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
