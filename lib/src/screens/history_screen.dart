import 'package:flutter/material.dart';

import '../data/banana_data.dart';
import '../models/banana_variety.dart';
import '../theme/app_colors.dart';
import '../widgets/app_card.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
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
              IconButton.filledTonal(onPressed: () {}, icon: const Icon(Icons.tune)),
              const SizedBox(width: 8),
              IconButton.filledTonal(onPressed: () {}, icon: const Icon(Icons.delete_outline)),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            decoration: InputDecoration(
              hintText: 'Search by variety name...',
              prefixIcon: const Icon(Icons.search),
              filled: true,
              fillColor: AppColors.card,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 14),
          const Row(
            children: [
              Expanded(child: _SummaryCard(value: '3', label: 'Total Scans')),
              SizedBox(width: 10),
              Expanded(child: _SummaryCard(value: '90%', label: 'Avg Confidence')),
              SizedBox(width: 10),
              Expanded(child: _SummaryCard(value: '3', label: 'Varieties Found')),
            ],
          ),
          const SizedBox(height: 18),
          const Text(
            'Recent',
            style: TextStyle(
              color: AppColors.muted,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 10),
          ...demoScanResults.map(
            (scan) => _HistoryTile(
              variety: scan.variety,
              confidence: scan.confidence,
              date: scan.dateLabel,
              source: scan.source,
              verified: scan.verified,
            ),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () {},
            icon: const Icon(Icons.refresh),
            label: const Text('Load More'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
              foregroundColor: AppColors.gold,
              side: const BorderSide(color: AppColors.border),
            ),
          ),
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

class _HistoryTile extends StatelessWidget {
  const _HistoryTile({
    required this.variety,
    required this.confidence,
    required this.date,
    required this.source,
    required this.verified,
  });

  final BananaVariety variety;
  final int confidence;
  final String date;
  final String source;
  final bool verified;

  @override
  Widget build(BuildContext context) {
    final statusColor = verified ? AppColors.freshGreen : AppColors.gold;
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
                child: Icon(Icons.spa, color: variety.color, size: 36),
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
                verified ? Icons.verified : Icons.info,
                color: statusColor,
                size: 16,
              ),
              const SizedBox(width: 5),
              Text(
                verified ? 'Verified' : 'Unverified',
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
}
