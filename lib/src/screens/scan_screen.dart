import 'package:flutter/material.dart';

import '../data/banana_data.dart';
import '../theme/app_colors.dart';
import '../widgets/app_card.dart';
import '../widgets/banana_art.dart';

class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key, required this.onScanComplete});

  final VoidCallback onScanComplete;

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  String? _selectedSource;

  void _selectImage(String source) {
    setState(() => _selectedSource = source);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$source image selected for demo prediction.'),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.cardAlt,
      ),
    );
  }

  void _runDemoScan() {
    if (_selectedSource == null) {
      _selectImage('Camera');
    }
    widget.onScanComplete();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
        children: [
          const _Header(),
          const SizedBox(height: 16),
          const _ScanStats(),
          const SizedBox(height: 16),
          AppCard(
            padding: EdgeInsets.zero,
            child: Stack(
              children: [
                BananaArt(
                  height: 250,
                  label: _selectedSource == null ? null : 'Demo image ready',
                ),
                Positioned.fill(
                  child: Padding(
                    padding: const EdgeInsets.all(28),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            _Corner(alignment: Alignment.topLeft),
                            const Spacer(),
                            _Corner(alignment: Alignment.topRight),
                          ],
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.34),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text(
                            'Position banana inside frame',
                            style: TextStyle(
                              color: AppColors.gold,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const Spacer(),
                        Row(
                          children: [
                            _Corner(alignment: Alignment.bottomLeft),
                            const Spacer(),
                            _Corner(alignment: Alignment.bottomRight),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  top: 14,
                  left: 14,
                  child: _StatusPill(
                    icon: _selectedSource == null
                        ? Icons.check_circle
                        : Icons.image_search,
                    label: _selectedSource == null
                        ? 'AI Ready'
                        : '$_selectedSource Selected',
                    color: _selectedSource == null
                        ? AppColors.freshGreen
                        : AppColors.gold,
                  ),
                ),
                const Positioned(
                  right: 14,
                  top: 14,
                  child: _StatusPill(
                    icon: Icons.center_focus_strong,
                    label: '224 x 224',
                    color: AppColors.blue,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _selectImage('Gallery'),
                  icon: const Icon(Icons.photo_library),
                  label: const Text('Gallery'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(58),
                    foregroundColor: AppColors.gold,
                    side: const BorderSide(color: AppColors.border),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => _selectImage('Camera'),
                  icon: const Icon(Icons.camera_alt),
                  label: const Text('Capture'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(58),
                    foregroundColor: AppColors.background,
                    backgroundColor: AppColors.gold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          FilledButton.icon(
            onPressed: _runDemoScan,
            icon: const Icon(Icons.auto_awesome),
            label: const Text('Run Demo Identification'),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(54),
              foregroundColor: AppColors.background,
              backgroundColor: AppColors.freshGreen,
              textStyle: const TextStyle(fontWeight: FontWeight.w900),
            ),
          ),
          const SectionTitle(title: 'Image Quality Tips', action: 'See all'),
          SizedBox(
            height: 132,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: const [
                _TipCard(
                  icon: Icons.wb_sunny,
                  title: 'Good Lighting',
                  text: 'Natural light works best.',
                ),
                SizedBox(width: 10),
                _TipCard(
                  icon: Icons.center_focus_strong,
                  title: 'Close-Up Shot',
                  text: 'Fill the frame with banana.',
                ),
                SizedBox(width: 10),
                _TipCard(
                  icon: Icons.cleaning_services,
                  title: 'Plain Background',
                  text: 'Avoid clutter behind fruit.',
                ),
              ],
            ),
          ),
          const SectionTitle(title: 'Recent Scans', action: 'View all'),
          ...demoScanResults.map(
            (scan) => AppCard(
              margin: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  Container(
                    width: 58,
                    height: 58,
                    decoration: BoxDecoration(
                      color: scan.variety.color.withOpacity(0.22),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      Icons.spa,
                      color: scan.variety.color,
                      size: 30,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          scan.variety.name,
                          style: const TextStyle(
                            color: AppColors.text,
                            fontWeight: FontWeight.w900,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${scan.dateLabel} - ${scan.confidence}% confidence',
                          style: const TextStyle(color: AppColors.muted),
                        ),
                      ],
                    ),
                  ),
                  _ConfidenceBadge(value: scan.confidence),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: AppColors.gold,
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Icon(Icons.energy_savings_leaf, color: AppColors.background),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'BananaID',
                style: TextStyle(
                  color: AppColors.text,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                ),
              ),
              Text(
                'Malaysian Varieties',
                style: TextStyle(
                  color: AppColors.mint,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        IconButton.filledTonal(
          onPressed: () {},
          icon: const Icon(Icons.notifications_none),
        ),
      ],
    );
  }
}

class _ScanStats extends StatelessWidget {
  const _ScanStats();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: const [
        Expanded(
          child: _MiniStat(
            icon: Icons.dataset,
            value: '5',
            label: 'Varieties',
            color: AppColors.gold,
          ),
        ),
        SizedBox(width: 10),
        Expanded(
          child: _MiniStat(
            icon: Icons.offline_bolt,
            value: 'TFLite',
            label: 'Demo Mode',
            color: AppColors.freshGreen,
          ),
        ),
        SizedBox(width: 10),
        Expanded(
          child: _MiniStat(
            icon: Icons.history,
            value: '3',
            label: 'Recent',
            color: AppColors.blue,
          ),
        ),
      ],
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({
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
          Icon(icon, color: color, size: 18),
          const SizedBox(height: 8),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.text,
              fontWeight: FontWeight.w900,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: AppColors.muted, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _Corner extends StatelessWidget {
  const _Corner({required this.alignment});

  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: alignment,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          border: Border(
            top: alignment.y < 0
                ? const BorderSide(color: AppColors.gold, width: 3)
                : BorderSide.none,
            bottom: alignment.y > 0
                ? const BorderSide(color: AppColors.gold, width: 3)
                : BorderSide.none,
            left: alignment.x < 0
                ? const BorderSide(color: AppColors.gold, width: 3)
                : BorderSide.none,
            right: alignment.x > 0
                ? const BorderSide(color: AppColors.gold, width: 3)
                : BorderSide.none,
          ),
        ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({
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
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: color.withOpacity(0.22),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 16),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(color: color, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}

class _TipCard extends StatelessWidget {
  const _TipCard({
    required this.icon,
    required this.title,
    required this.text,
  });

  final IconData icon;
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 156,
      child: AppCard(
        margin: EdgeInsets.zero,
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: AppColors.gold),
            const SizedBox(height: 12),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.text,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              text,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: AppColors.muted),
            ),
          ],
        ),
      ),
    );
  }
}

class _ConfidenceBadge extends StatelessWidget {
  const _ConfidenceBadge({required this.value});

  final int value;

  @override
  Widget build(BuildContext context) {
    final color = value >= 85 ? AppColors.freshGreen : AppColors.gold;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: color.withOpacity(0.16),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        '$value%',
        style: TextStyle(color: color, fontWeight: FontWeight.w900),
      ),
    );
  }
}
