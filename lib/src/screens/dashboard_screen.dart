// Home screen: summarizes the signed-in user's scan activity and provides
// shortcuts to scanning, history, the library, and app information.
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
    required this.onOpenLibrary,
    required this.onOpenAbout,
  });

  final AppUser user;
  final List<ScanResult> scans;
  final VoidCallback onStartScan;
  final VoidCallback onOpenHistory;
  final VoidCallback onOpenLibrary;
  final VoidCallback onOpenAbout;

  @override
  Widget build(BuildContext context) {
    final varietyCount = scans.map((scan) => scan.variety.name).toSet().length;
    final averageConfidence =
        scans.isEmpty
            ? 0
            : (scans.fold<int>(0, (total, scan) => total + scan.confidence) /
                    scans.length)
                .round();
    final varietyCounts = <String, int>{};
    for (final scan in scans) {
      varietyCounts.update(
        scan.variety.name,
        (count) => count + 1,
        ifAbsent: () => 1,
      );
    }
    final mostCommonVariety =
        varietyCounts.entries.isEmpty
            ? '—'
            : varietyCounts.entries
                .reduce((a, b) => a.value >= b.value ? a : b)
                .key;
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
                      style: TextStyle(
                        color: AppColors.text,
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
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
                child: Icon(Icons.energy_savings_leaf, color: AppColors.gold),
              ),
            ],
          ),
          SizedBox(height: 20),
          AppCard(
            color: AppColors.cardAlt,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.document_scanner_outlined,
                      color: AppColors.mint,
                    ),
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
                SizedBox(height: 8),
                Text(
                  'Capture or choose a clear image to identify a selected Malaysian variety.',
                  style: TextStyle(color: AppColors.muted, height: 1.35),
                ),
                SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: onStartScan,
                  icon: Icon(Icons.camera_alt),
                  label: Text('Start Scan'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(50),
                    backgroundColor: AppColors.gold,
                    foregroundColor: AppColors.background,
                  ),
                ),
              ],
            ),
          ),
          SectionTitle(title: 'Your Activity'),
          Column(
            children: [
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
                  SizedBox(width: 10),
                  Expanded(
                    child: _StatCard(
                      icon: Icons.spa_outlined,
                      value: '$varietyCount',
                      label: 'Varieties found',
                      color: AppColors.mint,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _StatCard(
                      icon: Icons.insights,
                      value: '$averageConfidence%',
                      label: 'Avg. confidence',
                      color: AppColors.blue,
                    ),
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: _StatCard(
                      icon: Icons.emoji_events_outlined,
                      value: mostCommonVariety,
                      label: 'Most identified',
                      color: AppColors.gold,
                    ),
                  ),
                ],
              ),
            ],
          ),
          SizedBox(height: 18),
          _FeedbackActivityChart(scans: scans),
          SectionTitle(title: 'Quick Access'),
          Row(
            children: [
              Expanded(
                child: _QuickAction(
                  icon: Icons.camera_alt_outlined,
                  label: 'Scan',
                  onPressed: onStartScan,
                ),
              ),
              SizedBox(width: 10),
              Expanded(
                child: _QuickAction(
                  icon: Icons.menu_book_outlined,
                  label: 'Library',
                  onPressed: onOpenLibrary,
                ),
              ),
              SizedBox(width: 10),
              Expanded(
                child: _QuickAction(
                  icon: Icons.history_outlined,
                  label: 'History',
                  onPressed: onOpenHistory,
                ),
              ),
              SizedBox(width: 10),
              Expanded(
                child: _QuickAction(
                  icon: Icons.info_outline,
                  label: 'About',
                  onPressed: onOpenAbout,
                ),
              ),
            ],
          ),
          SectionTitle(title: 'Recent Scans'),
          if (latestScans.isEmpty)
            _EmptyActivity(onStartScan: onStartScan)
          else ...[
            ...latestScans.map((scan) => _RecentScanTile(scan: scan)),
            SizedBox(height: 4),
            TextButton.icon(
              onPressed: onOpenHistory,
              icon: Icon(Icons.history),
              label: Text('Open full history'),
              style: TextButton.styleFrom(foregroundColor: AppColors.gold),
            ),
          ],
        ],
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.text,
        side: BorderSide(color: AppColors.border),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: AppColors.gold, size: 20),
          SizedBox(height: 5),
          Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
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
          SizedBox(height: 9),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: AppColors.text,
              fontSize: 17,
              fontWeight: FontWeight.w900,
            ),
          ),
          SizedBox(height: 3),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: AppColors.muted, fontSize: 11),
          ),
        ],
      ),
    );
  }
}

class _FeedbackActivityChart extends StatelessWidget {
  const _FeedbackActivityChart({required this.scans});

  final List<ScanResult> scans;

  @override
  Widget build(BuildContext context) {
    final counts = <_FeedbackCount>[
      _FeedbackCount(
        label: 'Marked correct',
        count:
            scans
                .where(
                  (scan) => scan.feedbackStatus == ScanFeedbackStatus.correct,
                )
                .length,
        color: AppColors.freshGreen,
      ),
      _FeedbackCount(
        label: 'Corrected label supplied',
        count:
            scans
                .where(
                  (scan) =>
                      scan.feedbackStatus == ScanFeedbackStatus.incorrect &&
                      scan.correctedLabel != null,
                )
                .length,
        color: AppColors.gold,
      ),
      _FeedbackCount(
        label: 'Incorrect, label needed',
        count:
            scans
                .where(
                  (scan) =>
                      scan.feedbackStatus == ScanFeedbackStatus.incorrect &&
                      scan.correctedLabel == null,
                )
                .length,
        color: AppColors.danger,
      ),
      _FeedbackCount(
        label: 'Not sure',
        count:
            scans
                .where(
                  (scan) => scan.feedbackStatus == ScanFeedbackStatus.unsure,
                )
                .length,
        color: AppColors.blue,
      ),
    ];
    final responseCount = counts.fold<int>(0, (sum, item) => sum + item.count);
    final maxCount = counts
        .map((item) => item.count)
        .reduce((a, b) => a > b ? a : b);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.bar_chart_rounded, color: AppColors.blue),
              SizedBox(width: 9),
              Expanded(
                child: Text(
                  'Scan feedback',
                  style: TextStyle(
                    color: AppColors.text,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              Text(
                '$responseCount responses',
                style: TextStyle(color: AppColors.muted, fontSize: 11),
              ),
            ],
          ),
          SizedBox(height: 6),
          Text(
            'Responses on this device. This is not model accuracy and does not retrain the model.',
            style: TextStyle(
              color: AppColors.muted,
              fontSize: 12,
              height: 1.35,
            ),
          ),
          if (responseCount == 0) ...[
            SizedBox(height: 14),
            Text(
              'Feedback counts will appear here after you review a scan.',
              style: TextStyle(color: AppColors.muted),
            ),
          ] else ...[
            SizedBox(height: 16),
            ...counts.map(
              (item) => _FeedbackBar(item: item, maxCount: maxCount),
            ),
          ],
        ],
      ),
    );
  }
}

class _FeedbackCount {
  const _FeedbackCount({
    required this.label,
    required this.count,
    required this.color,
  });

  final String label;
  final int count;
  final Color color;
}

class _FeedbackBar extends StatelessWidget {
  const _FeedbackBar({required this.item, required this.maxCount});

  final _FeedbackCount item;
  final int maxCount;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  item.label,
                  style: TextStyle(color: AppColors.text, fontSize: 12),
                ),
              ),
              Text(
                '${item.count}',
                style: TextStyle(
                  color: item.color,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          SizedBox(height: 5),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: maxCount == 0 ? 0 : item.count / maxCount,
              minHeight: 7,
              backgroundColor: AppColors.cardAlt,
              color: item.color,
            ),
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
          Icon(Icons.history_toggle_off, color: AppColors.gold, size: 36),
          SizedBox(height: 10),
          Text(
            'No scans yet',
            style: TextStyle(
              color: AppColors.text,
              fontSize: 17,
              fontWeight: FontWeight.w900,
            ),
          ),
          SizedBox(height: 5),
          Text(
            'Your latest identifications will appear here.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.muted),
          ),
          SizedBox(height: 12),
          TextButton(
            onPressed: onStartScan,
            child: Text('Scan your first banana'),
          ),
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
    final confidenceColor =
        scan.verified ? AppColors.freshGreen : AppColors.gold;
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
            child:
                imageBytes == null
                    ? Icon(Icons.spa, color: scan.variety.color)
                    : Image.memory(imageBytes, fit: BoxFit.cover),
          ),
          SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  scan.variety.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: AppColors.text,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  scan.dateLabel,
                  style: TextStyle(color: AppColors.muted, fontSize: 12),
                ),
              ],
            ),
          ),
          Text(
            '${scan.confidence}%',
            style: TextStyle(
              color: confidenceColor,
              fontWeight: FontWeight.w900,
            ),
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
