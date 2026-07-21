import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter/material.dart';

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
    this.onSave,
    this.isSaved = false,
  });

  final Uint8List? imageBytes;
  final String? source;
  final ScanResult? result;
  final VoidCallback? onSave;
  final bool isSaved;

  @override
  Widget build(BuildContext context) {
    final result = this.result ?? demoScanResults.first;
    final subtitle = source != null
        ? 'Identification from $source image'
        : 'AI analysis complete';
    final topMatches = [
      (name: result.variety.name, value: 96, color: AppColors.freshGreen),
      (name: 'Pisang Raja Udang', value: 3, color: AppColors.gold),
      (name: 'Others', value: 1, color: AppColors.muted),
    ];

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
        children: [
          const _ScreenHeader(),
          const SizedBox(height: 14),
          AppCard(
            padding: EdgeInsets.zero,
            child: Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: imageBytes != null
                      ? Image.memory(
                          imageBytes!,
                          height: 210,
                          width: double.infinity,
                          fit: BoxFit.cover,
                        )
                      : BananaArt(
                          height: 210,
                          label: result.variety.name,
                          accent: result.variety.color,
                        ),
                ),
                if (imageBytes != null)
                  Positioned.fill(
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                          colors: [
                            Colors.black.withValues(alpha: 0.28),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  ),
                Positioned(
                  top: 14,
                  left: 14,
                  child: _Pill(
                    icon: Icons.check_circle,
                    label: source != null ? 'AI Identified' : 'AI Identified',
                    color: AppColors.freshGreen,
                  ),
                ),
                Positioned(
                  right: 18,
                  bottom: 18,
                  child: Container(
                    width: 78,
                    height: 78,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.gold, width: 6),
                      color: Colors.black.withValues(alpha: 0.28),
                    ),
                    child: Center(
                      child: Text(
                        '${result.confidence}%',
                        style: const TextStyle(
                          color: AppColors.text,
                          fontWeight: FontWeight.w900,
                          fontSize: 20,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              subtitle,
              style: const TextStyle(
                color: AppColors.mint,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SectionTitle(title: 'Confidence Score', action: 'Top Matches'),
          AppCard(
            child: Column(
              children: topMatches
                  .map(
                    (match) => Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: _ConfidenceRow(
                        name: match.name,
                        value: match.value,
                        color: match.color,
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
          const SectionTitle(title: 'Trait Analysis'),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: 1.28,
            children: const [
              _TraitCard(icon: Icons.straighten, title: 'Size', value: '8-12 cm'),
              _TraitCard(icon: Icons.palette, title: 'Color', value: 'Deep Yellow'),
              _TraitCard(icon: Icons.timeline, title: 'Curvature', value: 'Compact'),
              _TraitCard(icon: Icons.eco, title: 'Ripeness', value: 'Stage 5'),
            ],
          ),
          const SectionTitle(title: 'Comparison Insights'),
          const AppCard(
            child: Column(
              children: [
                _InsightRow(
                  icon: Icons.check_circle,
                  title: 'Strong match on colour',
                  text: 'The golden-yellow hue matches Pisang Mas visual markers.',
                  color: AppColors.freshGreen,
                ),
                Divider(color: AppColors.border),
                _InsightRow(
                  icon: Icons.warning_amber,
                  title: 'Size needs attention',
                  text: 'Small varieties can look similar, so close-up images help.',
                  color: AppColors.gold,
                ),
              ],
            ),
          ),
          const SectionTitle(title: 'Actions'),
          FilledButton.icon(
            onPressed: () {
              onSave?.call();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    isSaved
                        ? 'This result is already saved.'
                        : 'Result saved to history.',
                  ),
                  behavior: SnackBarBehavior.floating,
                  backgroundColor: AppColors.cardAlt,
                ),
              );
            },
            icon: Icon(isSaved ? Icons.check_circle : Icons.save),
            label: Text(isSaved ? 'Saved to History' : 'Save to History'),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(54),
              foregroundColor: AppColors.background,
              backgroundColor: AppColors.gold.withValues(alpha: 0.95),
            ),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => VarietyDetailScreen(variety: result.variety),
                ),
              );
            },
            icon: const Icon(Icons.menu_book),
            label: const Text('Explore Variety'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(54),
              foregroundColor: AppColors.text,
              backgroundColor: AppColors.cardAlt.withValues(alpha: 0.20),
              side: const BorderSide(color: AppColors.glassBorder),
            ),
          ),
        ],
      ),
    );
  }
}

class _ScreenHeader extends StatelessWidget {
  const _ScreenHeader();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Identification Result',
                style: TextStyle(
                  color: AppColors.text,
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                ),
              ),
              Text('AI analysis complete', style: TextStyle(color: AppColors.mint)),
            ],
          ),
        ),
        _GlassIconButton(
          icon: Icons.share,
          onPressed: () {},
        ),
        const SizedBox(width: 8),
        _GlassIconButton(
          icon: Icons.bookmark_border,
          onPressed: () {},
        ),
      ],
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
          Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w800)),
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
            style: const TextStyle(
              color: AppColors.text,
              fontSize: 18,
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
