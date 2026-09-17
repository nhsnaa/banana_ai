import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../models/banana_variety.dart';
import '../theme/app_colors.dart';
import '../widgets/app_card.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({
    super.key,
    required this.scans,
    required this.onClearHistory,
  });

  final List<ScanResult> scans;
  final Future<void> Function() onClearHistory;

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filteredScans = widget.scans.where((scan) {
      final query = _query.trim().toLowerCase();
      if (query.isEmpty) return true;
      return scan.variety.name.toLowerCase().contains(query) ||
          scan.source.toLowerCase().contains(query) ||
          scan.dateLabel.toLowerCase().contains(query);
    }).toList();

    final totalScans = filteredScans.length;
    final uniqueVarieties = filteredScans.map((scan) => scan.variety.name).toSet().length;
    final averageConfidence = totalScans == 0
        ? 0
        : (filteredScans.fold<int>(0, (sum, scan) => sum + scan.confidence) / totalScans)
            .round();

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
        children: [
          Row(
            children: [
              const Expanded(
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
                    Text('Your past banana identifications', style: TextStyle(color: AppColors.muted)),
                  ],
                ),
              ),
              if (widget.scans.isNotEmpty)
                IconButton.filledTonal(
                  onPressed: () async {
                    await widget.onClearHistory();
                    if (!context.mounted) return;
                    setState(() {
                      _query = '';
                      _searchController.clear();
                    });
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Scan history cleared.'),
                        behavior: SnackBarBehavior.floating,
                        backgroundColor: AppColors.cardAlt,
                      ),
                    );
                  },
                  icon: const Icon(Icons.delete_outline),
                ),
            ],
          ),
          const SizedBox(height: 16),
          if (widget.scans.isEmpty)
            const _EmptyHistory()
          else ...[
            TextField(
              controller: _searchController,
              onChanged: (value) => setState(() => _query = value),
              decoration: InputDecoration(
                hintText: 'Search by variety name...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        onPressed: () {
                          setState(() {
                            _query = '';
                            _searchController.clear();
                          });
                        },
                        icon: const Icon(Icons.close),
                      ),
                filled: true,
                fillColor: AppColors.card,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _SummaryCard(
                    value: '$totalScans',
                    label: 'Total Scans',
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _SummaryCard(
                    value: '$averageConfidence%',
                    label: 'Avg Confidence',
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _SummaryCard(
                    value: '$uniqueVarieties',
                    label: 'Varieties Found',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            const Text(
              'Saved Scans',
              style: TextStyle(
                color: AppColors.muted,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 10),
            if (filteredScans.isEmpty)
              const _FilteredEmptyHistory()
            else
              ...filteredScans.map(
                (scan) => _HistoryTile(
                  variety: scan.variety,
                  confidence: scan.confidence,
                  date: scan.dateLabel,
                  source: scan.source,
                  verified: scan.verified,
                  imageThumbnailBase64: scan.imageThumbnailBase64,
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
            style: const TextStyle(
              color: AppColors.mint,
              fontSize: 20,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 4),
          Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
        ],
      ),
    );
  }
}

class _EmptyHistory extends StatelessWidget {
  const _EmptyHistory();

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(22),
      child: Column(
        children: const [
          Icon(Icons.history_toggle_off, color: AppColors.gold, size: 38),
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
            'Identify a banana and save the result to see it here.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.muted),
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
        children: const [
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
    this.imageThumbnailBase64,
  });

  final BananaVariety variety;
  final int confidence;
  final String date;
  final String source;
  final bool verified;
  final String? imageThumbnailBase64;

  @override
  Widget build(BuildContext context) {
    final statusColor = verified ? AppColors.freshGreen : AppColors.gold;
    final thumbnailBytes = _decodeThumbnail(imageThumbnailBase64);
    return AppCard(
      margin: const EdgeInsets.only(bottom: 10),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 76,
                height: 76,
                decoration: BoxDecoration(
                  color: variety.color.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(8),
                ),
                clipBehavior: Clip.antiAlias,
                child: thumbnailBytes == null
                    ? Icon(Icons.spa, color: variety.color, size: 36)
                    : Image.memory(thumbnailBytes, fit: BoxFit.cover),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      variety.name,
                      style: const TextStyle(
                        color: AppColors.text,
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(variety.scientificName, style: const TextStyle(color: AppColors.muted)),
                    const SizedBox(height: 8),
                    LinearProgressIndicator(
                      value: confidence / 100,
                      minHeight: 7,
                      borderRadius: BorderRadius.circular(8),
                      backgroundColor: AppColors.background,
                      valueColor: AlwaysStoppedAnimation<Color>(statusColor),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Text(
                '$confidence%',
                style: TextStyle(color: statusColor, fontWeight: FontWeight.w900),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(
                verified ? Icons.check_circle : Icons.warning_amber,
                color: statusColor,
                size: 16,
              ),
              const SizedBox(width: 5),
              Text(
                verified ? 'Confidence okay' : 'Review suggested',
                style: TextStyle(color: statusColor, fontWeight: FontWeight.w800),
              ),
              const SizedBox(width: 12),
              const Icon(Icons.camera_alt, color: AppColors.muted, size: 16),
              const SizedBox(width: 5),
              Text(source, style: const TextStyle(color: AppColors.muted)),
              const Spacer(),
              Text(date, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
            ],
          ),
        ],
      ),
    );
  }

  Uint8List? _decodeThumbnail(String? value) {
    if (value == null || value.isEmpty) return null;
    try {
      return base64Decode(value);
    } catch (_) {
      return null;
    }
  }
}
