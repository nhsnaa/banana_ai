import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../models/app_user.dart';
import '../models/banana_variety.dart';
import '../theme/app_colors.dart';
import '../widgets/app_card.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    super.key,
    required this.user,
    required this.scans,
    required this.onStartScan,
    required this.onOpenHistory,
  });

  final AppUser user;
  final List<ScanResult> scans;
  final VoidCallback onStartScan;
  final VoidCallback onOpenHistory;

  @override
  Widget build(BuildContext context) {
    final varietyCount = scans.map((scan) => scan.variety.name).toSet().length;
    final averageConfidence = scans.isEmpty
        ? 0
        : (scans.fold<int>(0, (total, scan) => total + scan.confidence) / scans.length).round();
    final latestScans = scans.take(3).toList();
    final firstName = user.name.trim().split(RegExp(r'\s+')).first;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Hello, $firstName',
                      style: const TextStyle(
                        color: AppColors.text,
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 3),
                    const Text(
                      'Your banana identification overview',
                      style: TextStyle(color: AppColors.muted),
                    ),
                  ],
                ),
              ),
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: AppColors.gold.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.border),
                ),
                child: const Icon(Icons.energy_savings_leaf, color: AppColors.gold),
              ),
            ],
          ),
          const SizedBox(height: 20),
          AppCard(
            color: AppColors.cardAlt,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.document_scanner_outlined, color: AppColors.mint),
                    SizedBox(width: 8),
                    Text(
                      'Identify a banana',
                      style: TextStyle(
                        color: AppColors.text,
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const Text(
                  'Capture or choose a clear image to identify a selected Malaysian variety.',
                  style: TextStyle(color: AppColors.muted, height: 1.35),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: onStartScan,
                  icon: const Icon(Icons.camera_alt),
                  label: const Text('Start Scan'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(50),
                    backgroundColor: AppColors.gold,
                    foregroundColor: AppColors.background,
                  ),
                ),
              ],
            ),
          ),
          const SectionTitle(title: 'Your Activity'),
          Row(
            children: [
              Expanded(
                child: _StatCard(
                  icon: Icons.history,
                  value: '${scans.length}',
                  label: 'Total scans',
                  color: AppColors.gold,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _StatCard(
                  icon: Icons.spa_outlined,
                  value: '$varietyCount',
                  label: 'Varieties',
                  color: AppColors.mint,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _StatCard(
                  icon: Icons.insights,
                  value: '$averageConfidence%',
                  label: 'Avg. confidence',
                  color: AppColors.blue,
                ),
              ),
            ],
          ),
          const SectionTitle(title: 'Recent Scans'),
          if (latestScans.isEmpty)
            _EmptyActivity(onStartScan: onStartScan)
          else ...[
            ...latestScans.map((scan) => _RecentScanTile(scan: scan)),
            const SizedBox(height: 4),
            TextButton.icon(
              onPressed: onOpenHistory,
              icon: const Icon(Icons.history),
              label: const Text('Open full history'),
              style: TextButton.styleFrom(foregroundColor: AppColors.gold),
            ),
          ],
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(height: 9),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: AppColors.text, fontSize: 17, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: AppColors.muted, fontSize: 11),
          ),
        ],
      ),
    );
  }
}

class _EmptyActivity extends StatelessWidget {
  const _EmptyActivity({required this.onStartScan});

  final VoidCallback onStartScan;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          const Icon(Icons.history_toggle_off, color: AppColors.gold, size: 36),
          const SizedBox(height: 10),
          const Text(
            'No scans yet',
            style: TextStyle(color: AppColors.text, fontSize: 17, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 5),
          const Text(
            'Your latest identifications will appear here.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.muted),
          ),
          const SizedBox(height: 12),
          TextButton(onPressed: onStartScan, child: const Text('Scan your first banana')),
        ],
      ),
    );
  }
}

class _RecentScanTile extends StatelessWidget {
  const _RecentScanTile({required this.scan});

  final ScanResult scan;

  @override
  Widget build(BuildContext context) {
    final imageBytes = _decodeThumbnail(scan.imageThumbnailBase64);
    final confidenceColor = scan.verified ? AppColors.freshGreen : AppColors.gold;
    return AppCard(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Container(
            width: 50,
            height: 50,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: scan.variety.color.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(8),
            ),
            child: imageBytes == null
                ? Icon(Icons.spa, color: scan.variety.color)
                : Image.memory(imageBytes, fit: BoxFit.cover),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  scan.variety.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppColors.text, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 3),
                Text(scan.dateLabel, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
              ],
            ),
          ),
          Text(
            '${scan.confidence}%',
            style: TextStyle(color: confidenceColor, fontWeight: FontWeight.w900),
          ),
        ],
      ),
    );
  }
}

Uint8List? _decodeThumbnail(String? value) {
  if (value == null || value.isEmpty) return null;
  try {
    return base64Decode(value);
  } catch (_) {
    return null;
  }
}
