// Displays locally cached scans, filtering/actions, and each saved scan's
// details; cloud updates are delivered through the parent main shell.
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../models/banana_variety.dart';
import '../theme/app_colors.dart';
import '../widgets/app_card.dart';
import 'result_screen.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({
    super.key,
    required this.scans,
    required this.onClearHistory,
    required this.onDeleteScan,
    required this.onFeedbackChanged,
    required this.onStartScan,
  });

  final List<ScanResult> scans;
  final Future<void> Function() onClearHistory;
  final Future<void> Function(ScanResult scan) onDeleteScan;
  final Future<void> Function(
    ScanResult scan,
    ScanFeedbackStatus status,
    String? correctedLabel,
  )
  onFeedbackChanged;
  final VoidCallback onStartScan;

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  Future<void> _exportCorrections() async {
    final corrections =
        widget.scans
            .where(
              (scan) =>
                  scan.feedbackStatus == ScanFeedbackStatus.incorrect &&
                  scan.correctedLabel != null,
            )
            .toList();
    if (corrections.isEmpty) return;

    String csvValue(String value) => '"${value.replaceAll('"', '""')}"';
    final rows = <List<String>>[
      [
        'date',
        'predicted_label',
        'suggested_label',
        'model_score_percent',
        'scan_source',
      ],
      ...corrections.map(
        (scan) => [
          scan.dateLabel,
          scan.variety.name,
          scan.correctedLabel!,
          scan.confidence.toString(),
          scan.source,
        ],
      ),
    ];
    final csv = rows.map((row) => row.map(csvValue).join(',')).join('\n');
    await Share.share(
      csv,
      subject: 'BananaID scan corrections (${corrections.length})',
    );
  }

  void _openSavedScan(ScanResult scan) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder:
            (_) => ResultScreen(
              imageBytes: _decodeThumbnail(scan.imageThumbnailBase64),
              source: scan.source,
              result: scan,
              isHistoryView: true,
              onDeleteScan: () => widget.onDeleteScan(scan),
              onFeedbackChanged:
                  (status, correctedLabel) =>
                      widget.onFeedbackChanged(scan, status, correctedLabel),
            ),
      ),
    );
  }

  Future<void> _confirmClearHistory() async {
    final shouldClear = await showDialog<bool>(
      context: context,
      builder:
          (dialogContext) => AlertDialog(
            title: Text('Clear scan history?'),
            content: Text(
              'All saved scan records will be removed from this device.',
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
                child: Text('Clear all'),
              ),
            ],
          ),
    );
    if (shouldClear != true) return;

    await widget.onClearHistory();
    if (!mounted) return;
    setState(() {
      _query = '';
      _searchController.clear();
    });
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('Scan history cleared.')));
  }

  Future<void> _confirmDeleteScan(ScanResult scan) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder:
          (dialogContext) => AlertDialog(
            title: Text('Delete this scan?'),
            content: Text(
              '${scan.variety.name} will be removed from your scan history.',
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
    if (shouldDelete != true) return;

    await widget.onDeleteScan(scan);
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('Scan removed from history.')));
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filteredScans =
        widget.scans.where((scan) {
          final query = _query.trim().toLowerCase();
          if (query.isEmpty) return true;
          return scan.variety.name.toLowerCase().contains(query) ||
              scan.source.toLowerCase().contains(query) ||
              scan.dateLabel.toLowerCase().contains(query);
        }).toList();

    final totalScans = filteredScans.length;
    final uniqueVarieties =
        filteredScans.map((scan) => scan.variety.name).toSet().length;
    final averageConfidence =
        totalScans == 0
            ? 0
            : (filteredScans.fold<int>(
                      0,
                      (sum, scan) => sum + scan.confidence,
                    ) /
                    totalScans)
                .round();

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Scan History',
                      style: TextStyle(
                        color: AppColors.text,
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Text(
                      'Your past banana identifications',
                      style: TextStyle(color: AppColors.muted),
                    ),
                  ],
                ),
              ),
              if (widget.scans.any(
                (scan) =>
                    scan.feedbackStatus == ScanFeedbackStatus.incorrect &&
                    scan.correctedLabel != null,
              ))
                IconButton.filledTonal(
                  tooltip: 'Export scan corrections',
                  onPressed: _exportCorrections,
                  icon: Icon(Icons.ios_share_rounded),
                ),
              if (widget.scans.isNotEmpty)
                IconButton.filledTonal(
                  tooltip: 'Clear all scan history',
                  onPressed: _confirmClearHistory,
                  icon: Icon(Icons.delete_outline),
                ),
            ],
          ),
          SizedBox(height: 16),
          if (widget.scans.isEmpty)
            _EmptyHistory(onStartScan: widget.onStartScan)
          else ...[
            TextField(
              controller: _searchController,
              onChanged: (value) => setState(() => _query = value),
              decoration: InputDecoration(
                hintText: 'Search by variety name...',
                prefixIcon: Icon(Icons.search),
                suffixIcon:
                    _query.isEmpty
                        ? null
                        : IconButton(
                          onPressed: () {
                            setState(() {
                              _query = '';
                              _searchController.clear();
                            });
                          },
                          icon: Icon(Icons.close),
                        ),
                filled: true,
                fillColor: AppColors.card,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _SummaryCard(
                    value: '$totalScans',
                    label: 'Total Scans',
                  ),
                ),
                SizedBox(width: 10),
                Expanded(
                  child: _SummaryCard(
                    value: '$averageConfidence%',
                    label: 'Avg Model Score',
                  ),
                ),
                SizedBox(width: 10),
                Expanded(
                  child: _SummaryCard(
                    value: '$uniqueVarieties',
                    label: 'Varieties Found',
                  ),
                ),
              ],
            ),
            SizedBox(height: 18),
            Text(
              'Saved Scans',
              style: TextStyle(
                color: AppColors.muted,
                fontWeight: FontWeight.w900,
              ),
            ),
            SizedBox(height: 10),
            if (filteredScans.isEmpty)
              _FilteredEmptyHistory()
            else
              ...filteredScans.map(
                (scan) => _HistoryTile(
                  variety: scan.variety,
                  confidence: scan.confidence,
                  date: scan.dateLabel,
                  source: scan.source,
                  verified: scan.verified,
                  feedbackStatus: scan.feedbackStatus,
                  imageThumbnailBase64: scan.imageThumbnailBase64,
                  onTap: () => _openSavedScan(scan),
                  onDelete: () => _confirmDeleteScan(scan),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: TextStyle(
              color: AppColors.mint,
              fontSize: 20,
              fontWeight: FontWeight.w900,
            ),
          ),
          SizedBox(height: 4),
          Text(label, style: TextStyle(color: AppColors.muted, fontSize: 12)),
        ],
      ),
    );
  }
}

class _EmptyHistory extends StatelessWidget {
  const _EmptyHistory({required this.onStartScan});

  final VoidCallback onStartScan;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      color: AppColors.cardAlt,
      padding: const EdgeInsets.all(22),
      child: Column(
        children: [
          Container(
            width: 66,
            height: 66,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.gold.withValues(alpha: 0.13),
              border: Border.all(color: AppColors.gold.withValues(alpha: 0.36)),
            ),
            child: Icon(
              Icons.history_toggle_off,
              color: AppColors.gold,
              size: 33,
            ),
          ),
          SizedBox(height: 12),
          Text(
            'No saved scans yet',
            style: TextStyle(
              color: AppColors.text,
              fontSize: 18,
              fontWeight: FontWeight.w900,
            ),
          ),
          SizedBox(height: 6),
          Text(
            'Completed banana identifications appear here automatically.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.muted, height: 1.4),
          ),
          SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: onStartScan,
              icon: Icon(Icons.camera_alt_rounded),
              label: Text('Start identifying'),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(50),
                backgroundColor: AppColors.gold,
                foregroundColor: AppColors.background,
                textStyle: TextStyle(fontWeight: FontWeight.w900),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FilteredEmptyHistory extends StatelessWidget {
  const _FilteredEmptyHistory();

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(22),
      child: Column(
        children: [
          Icon(Icons.search_off, color: AppColors.gold, size: 38),
          SizedBox(height: 12),
          Text(
            'No matching scans',
            style: TextStyle(
              color: AppColors.text,
              fontSize: 18,
              fontWeight: FontWeight.w900,
            ),
          ),
          SizedBox(height: 6),
          Text(
            'Try another banana variety, source, or date.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}

class _HistoryTile extends StatelessWidget {
  const _HistoryTile({
    required this.variety,
    required this.confidence,
    required this.date,
    required this.source,
    required this.verified,
    required this.feedbackStatus,
    required this.onTap,
    required this.onDelete,
    this.imageThumbnailBase64,
  });

  final BananaVariety variety;
  final int confidence;
  final String date;
  final String source;
  final bool verified;
  final ScanFeedbackStatus feedbackStatus;
  final VoidCallback onTap;
  final Future<void> Function() onDelete;
  final String? imageThumbnailBase64;

  @override
  Widget build(BuildContext context) {
    final statusColor = verified ? AppColors.freshGreen : AppColors.gold;
    final thumbnailBytes = _decodeThumbnail(imageThumbnailBase64);
    return Semantics(
      button: true,
      label: 'Open saved scan for ${variety.name}',
      child: GestureDetector(
        onTap: onTap,
        child: AppCard(
          margin: const EdgeInsets.only(bottom: 10),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: variety.color.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child:
                        thumbnailBytes == null
                            ? Icon(Icons.spa, color: variety.color, size: 36)
                            : Image.memory(thumbnailBytes, fit: BoxFit.cover),
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          variety.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: AppColors.text,
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          variety.scientificName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: AppColors.muted,
                            fontSize: 12,
                          ),
                        ),
                        SizedBox(height: 7),
                        LinearProgressIndicator(
                          value: confidence / 100,
                          minHeight: 7,
                          borderRadius: BorderRadius.circular(8),
                          backgroundColor: AppColors.background,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            statusColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: 8),
                  Text(
                    '$confidence%',
                    style: TextStyle(
                      color: statusColor,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Delete scan',
                    onPressed: onDelete,
                    icon: Icon(Icons.delete_outline),
                    color: AppColors.muted,
                  ),
                  Icon(Icons.chevron_right, color: AppColors.muted),
                ],
              ),
              SizedBox(height: 12),
              Wrap(
                spacing: 12,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  _HistoryMeta(
                    icon: _feedbackIcon(feedbackStatus),
                    label: _feedbackLabel(feedbackStatus),
                    color: _feedbackColor(feedbackStatus),
                  ),
                  _HistoryMeta(
                    icon: Icons.camera_alt,
                    label: source,
                    color: AppColors.muted,
                  ),
                  _HistoryMeta(
                    icon: Icons.schedule,
                    label: date,
                    color: AppColors.muted,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HistoryMeta extends StatelessWidget {
  const _HistoryMeta({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: color, size: 15),
        SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            color: color,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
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

String _feedbackLabel(ScanFeedbackStatus status) => switch (status) {
  ScanFeedbackStatus.unanswered => 'Not rated',
  ScanFeedbackStatus.correct => 'Marked correct',
  ScanFeedbackStatus.incorrect => 'Marked incorrect',
  ScanFeedbackStatus.unsure => 'Not sure',
};

Color _feedbackColor(ScanFeedbackStatus status) => switch (status) {
  ScanFeedbackStatus.unanswered => AppColors.muted,
  ScanFeedbackStatus.correct => AppColors.freshGreen,
  ScanFeedbackStatus.incorrect => AppColors.danger,
  ScanFeedbackStatus.unsure => AppColors.gold,
};

IconData _feedbackIcon(ScanFeedbackStatus status) => switch (status) {
  ScanFeedbackStatus.unanswered => Icons.help_outline,
  ScanFeedbackStatus.correct => Icons.check_circle_outline,
  ScanFeedbackStatus.incorrect => Icons.cancel_outlined,
  ScanFeedbackStatus.unsure => Icons.more_horiz,
};
