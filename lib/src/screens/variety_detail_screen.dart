import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../models/banana_variety.dart';
import '../theme/app_colors.dart';
import '../widgets/app_card.dart';

class VarietyDetailScreen extends StatelessWidget {
  const VarietyDetailScreen({super.key, required this.variety});

  final BananaVariety variety;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        top: false,
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            _VarietyHero(
              variety: variety,
              onBack: () => Navigator.of(context).pop(),
              onShare: () => _shareVariety(context),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _InfoPill(Icons.straighten, variety.length, AppColors.blue),
                      _InfoPill(Icons.category, variety.category, AppColors.freshGreen),
                    ],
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

class _VarietyHero extends StatelessWidget {
  const _VarietyHero({
    required this.variety,
    required this.onBack,
    required this.onShare,
  });

  final BananaVariety variety;
  final VoidCallback onBack;
  final VoidCallback onShare;

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;

    return SizedBox(
      height: 360 + topInset,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            variety.imageAsset,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) => ColoredBox(
              color: AppColors.cardAlt,
              child: Icon(Icons.eco_outlined, color: variety.color, size: 52),
            ),
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x4407140C),
                  Color(0x0007140C),
                  Color(0xF207140C),
                ],
                stops: [0, 0.42, 1],
              ),
            ),
          ),
          Positioned(
            top: topInset + 8,
            left: 16,
            right: 16,
            child: Row(
              children: [
                _HeroAction(icon: Icons.arrow_back, label: 'Back', onPressed: onBack),
                const Spacer(),
                _HeroAction(icon: Icons.share_outlined, label: 'Share variety', onPressed: onShare),
              ],
            ),
          ),
          Positioned(
            left: 20,
            right: 20,
            bottom: 22,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppColors.freshGreen.withValues(alpha: 0.88),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    variety.category.toUpperCase(),
                    style: const TextStyle(
                      color: AppColors.background,
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  variety.name,
                  style: const TextStyle(
                    color: AppColors.text,
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    shadows: [Shadow(color: Colors.black54, blurRadius: 12)],
                  ),
                ),
                Text(
                  variety.scientificName,
                  style: const TextStyle(
                    color: AppColors.text,
                    fontSize: 13,
                    shadows: [Shadow(color: Colors.black54, blurRadius: 8)],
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

class _HeroAction extends StatelessWidget {
  const _HeroAction({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: label,
      onPressed: onPressed,
      style: IconButton.styleFrom(
        backgroundColor: AppColors.background.withValues(alpha: 0.58),
        foregroundColor: AppColors.text,
        minimumSize: const Size(44, 44),
      ),
      icon: Icon(icon),
    );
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
