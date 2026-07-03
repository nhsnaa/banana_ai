import 'package:flutter/material.dart';

import '../data/banana_data.dart';
import '../theme/app_colors.dart';
import '../widgets/app_card.dart';
import '../widgets/banana_art.dart';
import 'variety_detail_screen.dart';

class ResultScreen extends StatelessWidget {
  const ResultScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final result = demoScanResults.first;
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
                BananaArt(
                  height: 210,
                  label: result.variety.name,
                  accent: result.variety.color,
                ),
                Positioned(
                  top: 14,
                  left: 14,
                  child: _Pill(
                    icon: Icons.check_circle,
                    label: 'AI Identified',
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
                      color: Colors.black.withOpacity(0.28),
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
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Demo result saved to history.'),
                  behavior: SnackBarBehavior.floating,
                  backgroundColor: AppColors.cardAlt,
                ),
              );
            },
            icon: const Icon(Icons.save),
            label: const Text('Save to History'),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(54),
              foregroundColor: AppColors.background,
              backgroundColor: AppColors.gold,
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
              foregroundColor: AppColors.gold,
              side: const BorderSide(color: AppColors.border),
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
        IconButton.filledTonal(onPressed: () {}, icon: const Icon(Icons.share)),
        const SizedBox(width: 8),
        IconButton.filledTonal(
          onPressed: () {},
          icon: const Icon(Icons.bookmark_border),
        ),
      ],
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
        color: color.withOpacity(0.22),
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
