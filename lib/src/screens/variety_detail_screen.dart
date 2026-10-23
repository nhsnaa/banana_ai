import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../models/banana_variety.dart';
import '../theme/app_colors.dart';
import '../widgets/app_card.dart';
import '../widgets/banana_art.dart';

class VarietyDetailScreen extends StatelessWidget {
  const VarietyDetailScreen({super.key, required this.variety});

  final BananaVariety variety;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
          children: [
            Row(
              children: [
                IconButton.filledTonal(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.arrow_back),
                ),
                const Spacer(),
                IconButton.filledTonal(
                  tooltip: 'Share variety',
                  onPressed: () => _shareVariety(context),
                  icon: const Icon(Icons.share),
                ),
              ],
            ),
            const SizedBox(height: 12),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  BananaArt(height: 210, label: variety.name, accent: variety.color),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        _InfoPill(Icons.straighten, variety.length, AppColors.blue),
                        _InfoPill(Icons.category, variety.category, AppColors.freshGreen),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Text(
              variety.scientificName,
              style: const TextStyle(color: AppColors.gold, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            Text(
              variety.description,
              style: const TextStyle(color: AppColors.text, height: 1.5, fontSize: 16),
            ),
            const SizedBox(height: 18),
            const Text(
              'Identification and Use',
              style: TextStyle(
                color: AppColors.text,
                fontSize: 18,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 10),
            _MarkerCard(
              icon: Icons.visibility_outlined,
              title: 'Visual Cues',
              text: variety.visualFeatures,
              color: AppColors.freshGreen,
            ),
            _MarkerCard(
              icon: Icons.restaurant,
              title: 'Flavour Profile',
              text: variety.flavour,
              color: AppColors.gold,
            ),
            _MarkerCard(
              icon: Icons.texture,
              title: 'Texture',
              text: variety.texture,
              color: AppColors.purple,
            ),
            _MarkerCard(
              icon: Icons.wb_sunny_outlined,
              title: 'Ripeness Cue',
              text: variety.ripenessCue,
              color: AppColors.blue,
            ),
            const SizedBox(height: 18),
            const Text(
              'Common Uses',
              style: TextStyle(
                color: AppColors.text,
                fontSize: 18,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: variety.commonUses
                  .map((use) => Chip(
                        label: Text(use),
                        avatar: const Icon(Icons.check_circle, size: 16),
                        backgroundColor: AppColors.card,
                        side: const BorderSide(color: AppColors.border),
                      ))
                  .toList(),
            ),
            const SizedBox(height: 18),
            AppCard(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.lightbulb, color: AppColors.gold),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Fun Fact',
                          style: TextStyle(
                            color: AppColors.text,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          variety.funFact,
                          style: const TextStyle(color: AppColors.muted, height: 1.4),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            AppCard(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.menu_book_outlined, color: AppColors.blue),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Reference Note',
                          style: TextStyle(
                            color: AppColors.text,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          variety.reference,
                          style: const TextStyle(color: AppColors.muted, height: 1.4),
                        ),
                      ],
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

  Future<void> _shareVariety(BuildContext context) async {
    final text = '''${variety.name}
${variety.scientificName}

Category: ${variety.category}
Typical size: ${variety.length.replaceFirst('Typical ', '')}
Visual cues: ${variety.visualFeatures}
Common uses: ${variety.commonUses.join(', ')}

Shared from BananaID.''';

    try {
      await Share.share(text, subject: variety.name);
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

class _InfoPill extends StatelessWidget {
  const _InfoPill(this.icon, this.label, this.color);

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 17),
          const SizedBox(width: 7),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.text,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _MarkerCard extends StatelessWidget {
  const _MarkerCard({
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
    return AppCard(
      margin: const EdgeInsets.only(bottom: 10),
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
