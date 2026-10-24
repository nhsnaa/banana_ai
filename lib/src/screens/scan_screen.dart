import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../models/banana_variety.dart';
import '../services/banana_classifier.dart';
import '../theme/app_colors.dart';
import '../widgets/app_card.dart';

class ScanScreen extends StatefulWidget {
  const ScanScreen({
    super.key,
    required this.onScanComplete,
    required this.showImageTips,
  });

  final Future<void> Function(
    Uint8List imageBytes,
    String source,
    ScanResult result,
  ) onScanComplete;
  final bool showImageTips;

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  final ImagePicker _picker = ImagePicker();
  final BananaClassifier _classifier = BananaClassifier();
  Uint8List? _selectedImageBytes;
  String? _selectedSource;
  bool _isAnalyzing = false;
  bool _showModelScopeNotice = true;

  @override
  void dispose() {
    _classifier.close();
    super.dispose();
  }

  Future<void> _selectImage(ImageSource source, String label) async {
    if (_isAnalyzing) return;

    final pickedFile = await _picker.pickImage(
      source: source,
      imageQuality: 85,
      maxWidth: 1280,
      maxHeight: 1280,
    );
    if (pickedFile == null) return;

    final bytes = await pickedFile.readAsBytes();
    if (!mounted) return;

    setState(() {
      _selectedImageBytes = bytes;
      _selectedSource = label;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$label image selected, ready for scan.'),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.cardAlt,
      ),
    );
  }

  Future<void> _identifyBanana() async {
    if (_selectedImageBytes == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a camera or gallery image first.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _isAnalyzing = true);
    try {
      final prediction = await _classifier.classify(_selectedImageBytes!);
      await Future<void>.delayed(const Duration(milliseconds: 900));
      if (!mounted) return;

      if (prediction.isNonBanana) {
        setState(() => _isAnalyzing = false);
        await _showUnsupportedImage(prediction.confidence);
        return;
      }

      final result = ScanResult(
        variety: prediction.variety!,
        confidence: prediction.confidence,
        dateLabel: 'Just now',
        source: _selectedSource ?? 'Camera',
        verified: prediction.confidence >= 70,
      );

      setState(() => _isAnalyzing = false);
      await widget.onScanComplete(
        _selectedImageBytes!,
        _selectedSource ?? 'Camera',
        result,
      );
    } catch (error) {
      debugPrint('Banana classifier error: $error');
      if (!mounted) return;
      setState(() => _isAnalyzing = false);
      await _showPredictionError();
    }
  }

  Future<void> _showUnsupportedImage(int confidence) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.card,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        title: const Row(
          children: [
            Icon(Icons.image_not_supported_outlined, color: AppColors.gold),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Unsupported image',
                style: TextStyle(
                  color: AppColors.text,
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ],
        ),
        content: Text(
          'This image does not appear to show one of the selected banana varieties ($confidence% confidence). Choose a clear photo of a supported banana fruit and try again.',
          style: const TextStyle(color: AppColors.muted, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Close'),
          ),
          FilledButton.icon(
            onPressed: () {
              final useCamera = _selectedSource == 'Camera';
              Navigator.of(dialogContext).pop();
              _selectImage(
                useCamera ? ImageSource.camera : ImageSource.gallery,
                useCamera ? 'Camera' : 'Gallery',
              );
            },
            icon: const Icon(Icons.image_search),
            label: const Text('Choose Another'),
            style: FilledButton.styleFrom(
              foregroundColor: AppColors.background,
              backgroundColor: AppColors.gold,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showPredictionError() async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.card,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          title: const Row(
            children: [
              Icon(Icons.image_not_supported_outlined, color: AppColors.gold),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Could not analyze image',
                  style: TextStyle(
                    color: AppColors.text,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          content: const Text(
            'Try a clear photo with the banana visible, well lit, and filling most of the frame.',
            style: TextStyle(color: AppColors.muted, height: 1.4),
          ),
          actions: [
            TextButton(
              onPressed: () {
                final useCamera = _selectedSource == 'Camera';
                Navigator.of(dialogContext).pop();
                _selectImage(
                  useCamera ? ImageSource.camera : ImageSource.gallery,
                  useCamera ? 'Camera' : 'Gallery',
                );
              },
              child: const Text('Choose Another'),
            ),
            FilledButton.icon(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                _identifyBanana();
              },
              icon: const Icon(Icons.refresh),
              label: const Text('Try Again'),
              style: FilledButton.styleFrom(
                foregroundColor: AppColors.background,
                backgroundColor: AppColors.gold,
              ),
            ),
          ],
        );
      },
    );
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
          const SizedBox(height: 12),
          AppCard(
            padding: const EdgeInsets.all(8),
            child: Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: _selectedImageBytes != null
                      ? Image.memory(
                          _selectedImageBytes!,
                          height: 230,
                          width: double.infinity,
                          fit: BoxFit.cover,
                        )
                      : const _EmptyScanPreview(),
                ),
                if (_selectedImageBytes != null)
                  Positioned(
                    left: 10,
                    bottom: 10,
                    child: _StatusPill(
                      icon: _selectedSource == null
                          ? Icons.image_outlined
                          : Icons.check_circle_outline,
                      label: _selectedSource == null
                          ? 'Image ready'
                          : '$_selectedSource image',
                      color: AppColors.freshGreen,
                    ),
                  ),
                if (_isAnalyzing)
                  const Positioned.fill(child: _AnalysisOverlay()),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _isAnalyzing
                      ? null
                      : () => _selectImage(ImageSource.gallery, 'Gallery'),
                  icon: const Icon(Icons.photo_library),
                  label: const Text('Gallery'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(54),
                    foregroundColor: AppColors.gold,
                    side: const BorderSide(color: AppColors.border),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.icon(
                  onPressed: _isAnalyzing
                      ? null
                      : () => _selectImage(ImageSource.camera, 'Camera'),
                  icon: const Icon(Icons.camera_alt),
                  label: const Text('Capture'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(54),
                    foregroundColor: AppColors.background,
                    backgroundColor: AppColors.gold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          FilledButton.icon(
            onPressed: _isAnalyzing ? null : _identifyBanana,
            icon: _isAnalyzing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.4,
                      color: AppColors.background,
                    ),
                  )
                : const Icon(Icons.auto_awesome),
            label: Text(_isAnalyzing ? 'Analyzing image' : 'Identify banana'),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
              foregroundColor: AppColors.background,
              backgroundColor: AppColors.freshGreen,
              textStyle: const TextStyle(fontWeight: FontWeight.w900),
            ),
          ),
          if (_showModelScopeNotice) ...[
            const SizedBox(height: 10),
            AppCard(
              color: AppColors.cardAlt,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  const Icon(Icons.info_outline, color: AppColors.gold, size: 19),
                  const SizedBox(width: 9),
                  const Expanded(
                    child: Text(
                      'For best results, photograph one supported banana fruit clearly.',
                      style: TextStyle(color: AppColors.muted, fontSize: 12, height: 1.35),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Dismiss notice',
                    visualDensity: VisualDensity.compact,
                    onPressed: () => setState(() => _showModelScopeNotice = false),
                    icon: const Icon(Icons.close, color: AppColors.muted, size: 18),
                  ),
                ],
              ),
            ),
          ],
          if (widget.showImageTips) ...[
            const SectionTitle(title: 'Photo tips'),
            const _PhotoTipsRow(),
          ],
        ],
      ),
    );
  }
}

class _EmptyScanPreview extends StatelessWidget {
  const _EmptyScanPreview();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 230,
      width: double.infinity,
      color: AppColors.cardAlt,
      child: const Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.add_photo_alternate_outlined, size: 38, color: AppColors.gold),
          SizedBox(height: 10),
          Text(
            'Choose or capture a banana image',
            style: TextStyle(color: AppColors.text, fontWeight: FontWeight.w700),
          ),
          SizedBox(height: 4),
          Text(
            'Your image preview will appear here',
            style: TextStyle(color: AppColors.muted, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _PhotoTipsRow extends StatelessWidget {
  const _PhotoTipsRow();

  @override
  Widget build(BuildContext context) {
    return const Row(
      children: [
        Expanded(child: _PhotoTip(icon: Icons.wb_sunny_outlined, label: 'Good light')),
        SizedBox(width: 8),
        Expanded(child: _PhotoTip(icon: Icons.center_focus_strong, label: 'Fill frame')),
        SizedBox(width: 8),
        Expanded(child: _PhotoTip(icon: Icons.layers_clear, label: 'Plain background')),
      ],
    );
  }
}

class _PhotoTip extends StatelessWidget {
  const _PhotoTip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 54),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 17, color: AppColors.freshGreen),
          const SizedBox(height: 4),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: AppColors.muted, fontSize: 10),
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
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: AppColors.cardAlt.withValues(alpha: 0.26),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.glassBorder, width: 1.3),
          ),
          child: IconButton(
            tooltip: 'Notifications',
            onPressed: () {
              showModalBottomSheet<void>(
                context: context,
                backgroundColor: AppColors.card,
                showDragHandle: true,
                builder: (sheetContext) => SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(22, 10, 22, 28),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.notifications_none, color: AppColors.gold, size: 38),
                        const SizedBox(height: 12),
                        const Text(
                          'No notifications yet',
                          style: TextStyle(
                            color: AppColors.text,
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Your saved scans and identification results are available in History.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: AppColors.muted, height: 1.4),
                        ),
                        const SizedBox(height: 16),
                        TextButton(
                          onPressed: () => Navigator.of(sheetContext).pop(),
                          child: const Text('Close'),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
            icon: const Icon(Icons.notifications_none),
            color: AppColors.text,
            splashRadius: 22,
          ),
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
            icon: Icons.center_focus_strong,
            value: 'On-device',
            label: 'AI analysis',
            color: AppColors.gold,
          ),
        ),
        SizedBox(width: 10),
        Expanded(
          child: _MiniStat(
            icon: Icons.eco_outlined,
            value: '5 types',
            label: 'Banana varieties',
            color: AppColors.freshGreen,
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
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.text,
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppColors.muted, fontSize: 10),
                ),
              ],
            ),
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

class _AnalysisOverlay extends StatelessWidget {
  const _AnalysisOverlay();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.background.withValues(alpha: 0.82),
      ),
      child: Center(
        child: Container(
          width: 220,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.border),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.28),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: AppColors.gold.withValues(alpha: 0.16),
                  shape: BoxShape.circle,
                ),
                child: const Padding(
                  padding: EdgeInsets.all(12),
                  child: CircularProgressIndicator(
                    strokeWidth: 3,
                    color: AppColors.gold,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Analyzing image',
                style: TextStyle(
                  color: AppColors.text,
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 5),
              const Text(
                'Checking colour, shape, and texture',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.muted,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 16),
              TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 0.12, end: 0.88),
                duration: const Duration(milliseconds: 850),
                curve: Curves.easeOutCubic,
                builder: (context, value, _) {
                  return ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: value,
                      minHeight: 6,
                      backgroundColor: AppColors.background,
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        AppColors.freshGreen,
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 9),
              const Text(
                'Running MobileNetV2 on this device',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.mint, fontSize: 11),
              ),
            ],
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
        color: color.withValues(alpha: 0.22),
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


