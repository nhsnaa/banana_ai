// Static information about the app and its project scope.
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../widgets/app_card.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
          children: [
            Row(
              children: [
                IconButton(
                  tooltip: 'Back',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: Icon(Icons.arrow_back),
                ),
                SizedBox(width: 6),
                Text(
                  'About BananaID',
                  style: TextStyle(
                    color: AppColors.text,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
            SizedBox(height: 12),
            AppCard(
              color: AppColors.cardAlt,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.energy_savings_leaf,
                    color: AppColors.gold,
                    size: 32,
                  ),
                  SizedBox(height: 14),
                  Text(
                    'A Mobile-Based Artificial Intelligence System for Identifying Selected Malaysian Banana Varieties',
                    style: TextStyle(
                      color: AppColors.text,
                      fontSize: 19,
                      fontWeight: FontWeight.w900,
                      height: 1.3,
                    ),
                  ),
                  SizedBox(height: 12),
                  Text(
                    'BananaID uses ResNet50 with TensorFlow Lite for on-device banana classification. Gemini can provide a separate visual second opinion and ripeness guidance when internet access is available. Scan history is stored locally and synced to the signed-in account when connected.',
                    style: TextStyle(color: AppColors.muted, height: 1.5),
                  ),
                ],
              ),
            ),
            SectionTitle(title: 'Researcher'),
            _AboutDetail(
              icon: Icons.person_outline,
              title: 'Student researcher',
              value: 'Nurul Hasnaa Binti Marmin',
            ),
            SectionTitle(title: 'Institution'),
            _AboutDetail(
              icon: Icons.school_outlined,
              title: 'Faculty',
              value: 'Faculty of Data Science and Computing',
            ),
            SizedBox(height: 10),
            _AboutDetail(
              icon: Icons.account_balance_outlined,
              title: 'University',
              value: 'Universiti Malaysia Kelantan (UMK)',
            ),
            SizedBox(height: 18),
            Center(
              child: Text(
                'Final Year Project · 2026',
                style: TextStyle(color: AppColors.muted, fontSize: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AboutDetail extends StatelessWidget {
  const _AboutDetail({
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
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.gold, size: 21),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(color: AppColors.muted, fontSize: 12),
                ),
                SizedBox(height: 4),
                Text(
                  value,
                  style: TextStyle(
                    color: AppColors.text,
                    fontWeight: FontWeight.w800,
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
