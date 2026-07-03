import 'package:flutter/material.dart';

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
                IconButton.filledTonal(onPressed: () {}, icon: const Icon(Icons.share)),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: () {},
                  icon: const Icon(Icons.bookmark),
                  style: IconButton.styleFrom(backgroundColor: AppColors.gold),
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
                        _InfoPill(Icons.star, '${variety.rating}', AppColors.gold),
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
              'Key Identifying Markers',
              style: TextStyle(
                color: AppColors.text,
                fontSize: 18,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 10),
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
              icon: Icons.place,
              title: 'Common Region',
              text: variety.region,
              color: AppColors.freshGreen,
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
          ],
        ),
      ),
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
