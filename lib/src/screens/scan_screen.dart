// Photo input and prediction UI: picks a still image, calls the platform
// classifier, handles unsupported/error cases, then reports a result upward.
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../models/banana_variety.dart';
import '../services/activity_log_service.dart';
import '../services/app_preferences_store.dart';
import '../services/banana_classifier.dart';
import '../services/inbox_service.dart';
import '../services/gemini_banana_service.dart';
import '../theme/app_colors.dart';
import '../widgets/app_card.dart';
import '../widgets/inbox_sheet.dart';
import 'data_notice_screen.dart';

class ScanScreen extends StatefulWidget {
  const ScanScreen({
    super.key,
    required this.onScanComplete,
    required this.showImageTips,
    required this.userId,
    this.onOpenHistory,
  });

  final Future<void> Function(
    Uint8List imageBytes,
    String source,
    ScanResult result,
  )
  onScanComplete;
  final bool showImageTips;

  /// Needed for the inbox: only this user's saved scans are counted.
  final int userId;

  /// Lets the pending-answer item take the reader to History.
  final VoidCallback? onOpenHistory;

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  final ImagePicker _picker = ImagePicker();
  final AppPreferencesStore _preferences = AppPreferencesStore();
  final InboxService _inbox = InboxService();
  final ActivityLogService _activity = ActivityLogService();
  int _pendingReviews = 0;
  final BananaClassifier _classifier = BananaClassifier();
  final GeminiBananaService _gemini = GeminiBananaService();
  Uint8List? _selectedImageBytes;
  String? _selectedSource;
  bool _isAnalyzing = false;
  String _analysisStage = 'Preparing image';
  bool _showModelScopeNotice = true;

  @override
  void initState() {
    super.initState();
    unawaited(_refreshInbox());
  }

  /// Keeps the badge honest: a count that is only refreshed on open would lie the
  /// moment a scan is answered somewhere else.
  Future<void> _refreshInbox() async {
    try {
      final items = await _inbox.load(userId: widget.userId);
      if (!mounted) return;
      setState(() {
        _pendingReviews =
            items.where((item) => item.kind == InboxKind.pendingReview).length;
      });
    } catch (error) {
      debugPrint('Unable to build the inbox: $error');
    }
  }

  Future<void> _openInbox() async {
    List<InboxItem> items;
    try {
      items = await _inbox.load(userId: widget.userId);
    } catch (error) {
      debugPrint('Unable to build the inbox: $error');
      items = const [];
    }
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.card,
      showDragHandle: true,
      builder:
          (_) => InboxSheet(
            items: items,
            onOpenHistory: widget.onOpenHistory,
          ),
    );
    // The sheet may have been left after answering a card in History.
    await _refreshInbox();
  }

  @override
  void dispose() {
    unawaited(_classifier.close());
    _gemini.close();
    super.dispose();
  }

  Future<void> _selectImage(ImageSource source, String label) async {
    // Pick a still photo and keep its bytes for the next classify action.
    if (_isAnalyzing) return;

    // No photo is captured before the participant has read what is stored and
    // where it goes. Asked once per install; withdrawal clears the answer.
    if (!await _preferences.hasAcceptedDataNotice()) {
      if (!mounted) return;
      unawaited(_activity.record(ActivityEvent.noticeShown));
      final accepted = await showDataNotice(context);
      unawaited(
        _activity.record(
          accepted ? ActivityEvent.noticeAccepted : ActivityEvent.noticeDeclined,
        ),
      );
      if (!accepted) return;
      await _preferences.acceptDataNotice();
      if (!mounted) return;
    }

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
    // Run inference, handle non-banana/error cases, and return valid results.
    final imageBytes = _selectedImageBytes;
    if (imageBytes == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Please select a camera or gallery image first.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() {
      _isAnalyzing = true;
      _analysisStage = 'Running ResNet50 on this device';
    });
    final stopwatch = Stopwatch()..start();
    unawaited(
      _activity.record(
        ActivityEvent.scanStarted,
        detail: {'source': _selectedSource ?? 'Camera'},
      ),
    );
    try {
      final prediction = await _classifier.classify(imageBytes);
      if (!mounted) return;
      final modelLabel =
          prediction.isNonBanana
              ? 'non-banana'
              : prediction.variety?.name ?? 'Unknown';
      GeminiScanInsight? geminiInsight;
      var geminiStatus = _gemini.isConfigured ? 'failed' : 'not_configured';
      setState(() {
        _analysisStage = 'Checking variety and ripeness';
      });
      try {
        geminiInsight = await _gemini.analyzeImage(
          imageBytes,
          identifySpecies: true,
        );
        if (geminiInsight != null) {
          geminiStatus = 'received';
          debugPrint('Gemini banana insight received.');
        }
      } catch (error) {
        debugPrint('Gemini banana insight unavailable: $error');
      }
      await Future<void>.delayed(Duration(milliseconds: 900));
      if (!mounted) return;

      final predictedVariety = prediction.variety;
      if (predictedVariety == null) {
        setState(() => _isAnalyzing = false);
        await _showUnsupportedImage(prediction.confidence, geminiInsight);
        return;
      }

      final result = ScanResult(
        variety: predictedVariety,
        confidence: prediction.confidence,
        dateLabel: 'Just now',
        source: _selectedSource ?? 'Camera',
        verified: prediction.confidence >= 70,
        alternatives: _alternativesFor(prediction.scores, predictedVariety),
        hasCompleteTopThree: prediction.hasCompleteTopThree,
        geminiInsight: geminiInsight,
        modelPredictionLabel: modelLabel,
        modelPredictionConfidence: prediction.confidence,
        geminiStatus: geminiStatus,
      );

      setState(() => _isAnalyzing = false);
      stopwatch.stop();
      unawaited(
        _activity.record(
          ActivityEvent.scanCompleted,
          detail: {
            'ms': stopwatch.elapsedMilliseconds,
            'confidence': result.confidence,
            'variety': result.variety.name,
            'gemini': geminiStatus,
            'source': _selectedSource ?? 'Camera',
          },
        ),
      );
      await widget.onScanComplete(
        imageBytes,
        _selectedSource ?? 'Camera',
        result,
      );
      // A new saved scan changes both the pending count and the "last scan" line.
      await _refreshInbox();
    } catch (error) {
      debugPrint('Banana classifier error: $error');
      unawaited(
        _activity.record(
          ActivityEvent.scanFailed,
          detail: {'error': error.runtimeType.toString()},
        ),
      );
      if (!mounted) return;
      setState(() => _isAnalyzing = false);
      await _showPredictionError(error);
    }
  }

  static const _modelLabels = [
    'Pisang Cavendish',
    'Pisang Mas',
    'Pisang Raja Udang',
    'Pisang Shaba',
    'Pisang Tanduk',
    'Non-banana',
  ];

  List<PredictionAlternative> _alternativesFor(
    List<double> scores,
    BananaVariety selected,
  ) {
    final alternatives = <PredictionAlternative>[];
    for (var i = 0; i < scores.length && i < _modelLabels.length; i++) {
      final label = _modelLabels[i];
      if (label == selected.name) continue;
      alternatives.add(
        PredictionAlternative(
          name: label,
          score: (scores[i] * 100).round().clamp(0, 100).toInt(),
        ),
      );
    }
    alternatives.sort((a, b) => b.score.compareTo(a.score));
    return alternatives.take(2).toList(growable: false);
  }

  Future<void> _showUnsupportedImage(
    int confidence,
    GeminiScanInsight? geminiInsight,
  ) async {
    final geminiLabel = geminiInsight?.suggestedVariety?.trim();
    await showDialog<void>(
      context: context,
      builder:
          (dialogContext) => AlertDialog(
            scrollable: true,
            backgroundColor: AppColors.card,
            surfaceTintColor: Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            title: Row(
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
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'The on-device model matched this image to the non-banana class (score: $confidence%). If this is a banana, it may be outside the five supported varieties or difficult to see clearly.',
                  style: TextStyle(color: AppColors.muted, height: 1.4),
                ),
                if (geminiLabel != null && geminiLabel.isNotEmpty) ...[
                  SizedBox(height: 12),
                  Text(
                    'Gemini visual suggestion: $geminiLabel',
                    style: TextStyle(
                      color: AppColors.gold,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  if (geminiInsight!.reason.isNotEmpty) ...[
                    SizedBox(height: 5),
                    Text(
                      geminiInsight.reason,
                      style: TextStyle(color: AppColors.muted, height: 1.4),
                    ),
                  ],
                  SizedBox(height: 8),
                  Text(
                    'This is a separate AI suggestion, not a confirmed result.',
                    style: TextStyle(color: AppColors.muted, fontSize: 12),
                  ),
                ] else if (geminiInsight == null) ...[
                  SizedBox(height: 12),
                  Text(
                    'Gemini could not provide a second opinion for this scan.',
                    style: TextStyle(color: AppColors.muted, fontSize: 12),
                  ),
                ],
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: Text('Close'),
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
                icon: Icon(Icons.image_search),
                label: Text('Choose Another'),
                style: FilledButton.styleFrom(
                  foregroundColor: AppColors.background,
                  backgroundColor: AppColors.gold,
                ),
              ),
            ],
          ),
    );
  }

  Future<void> _showPredictionError(Object error) async {
    final message =
        error is UnsupportedError
            ? 'Real banana identification is available in the BananaID Android app.'
            : 'Try a clear photo with the banana visible, well lit, and filling most of the frame.';
    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.card,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          title: Row(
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
          content: Text(
            message,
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
              child: Text('Choose Another'),
            ),
            FilledButton.icon(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                _identifyBanana();
              },
              icon: Icon(Icons.refresh),
              label: Text('Try Again'),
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
          _Header(pendingCount: _pendingReviews, onOpenInbox: _openInbox),
          SizedBox(height: 20),
          AppCard(
            padding: const EdgeInsets.all(6),
            child: Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: SizedBox(
                    height: 252,
                    width: double.infinity,
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 280),
                      switchInCurve: Curves.easeOutCubic,
                      switchOutCurve: Curves.easeIn,
                      layoutBuilder: (currentChild, previousChildren) {
                        return Stack(
                          alignment: Alignment.center,
                          fit: StackFit.expand,
                          children: [
                            ...previousChildren,
                            if (currentChild != null) currentChild,
                          ],
                        );
                      },
                      child:
                          _selectedImageBytes != null
                              ? Image.memory(
                                _selectedImageBytes!,
                                key: ValueKey(_selectedImageBytes!.length),
                                width: double.infinity,
                                height: 252,
                                fit: BoxFit.cover,
                              )
                              : _EmptyScanPreview(),
                    ),
                  ),
                ),
                if (_selectedImageBytes != null)
                  Positioned(
                    left: 10,
                    bottom: 10,
                    child: _StatusPill(
                      icon:
                          _selectedSource == null
                              ? Icons.image_outlined
                              : Icons.check_circle_outline,
                      label:
                          _selectedSource == null
                              ? 'Image ready'
                              : '$_selectedSource image',
                      color: AppColors.freshGreen,
                    ),
                  ),
                if (_isAnalyzing)
                  Positioned.fill(
                    child: _AnalysisOverlay(status: _analysisStage),
                  ),
              ],
            ),
          ),
          SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed:
                      _isAnalyzing
                          ? null
                          : () => _selectImage(ImageSource.gallery, 'Gallery'),
                  icon: Icon(Icons.photo_library),
                  label: Text('Gallery'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(54),
                    foregroundColor: AppColors.gold,
                    side: BorderSide(color: AppColors.border),
                  ),
                ),
              ),
              SizedBox(width: 12),
              Expanded(
                child: FilledButton.icon(
                  onPressed:
                      _isAnalyzing
                          ? null
                          : () => _selectImage(ImageSource.camera, 'Camera'),
                  icon: Icon(Icons.camera_alt),
                  label: Text('Capture'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(54),
                    foregroundColor: AppColors.background,
                    backgroundColor: AppColors.gold,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 10),
          FilledButton.icon(
            onPressed:
                _isAnalyzing || _selectedImageBytes == null
                    ? null
                    : _identifyBanana,
            icon:
                _isAnalyzing
                    ? SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.4,
                        color: AppColors.background,
                      ),
                    )
                    : Icon(Icons.auto_awesome),
            label: Text(
              _isAnalyzing
                  ? 'Analyzing image'
                  : _selectedImageBytes == null
                  ? 'Choose an image to identify'
                  : 'Identify banana',
            ),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
              foregroundColor: AppColors.background,
              backgroundColor: AppColors.freshGreen,
              textStyle: TextStyle(fontWeight: FontWeight.w900),
            ),
          ),
          if (_showModelScopeNotice) ...[
            SizedBox(height: 10),
            AppCard(
              color: AppColors.cardAlt,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  Icon(Icons.info_outline, color: AppColors.gold, size: 19),
                  SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      'For best results, photograph one supported banana fruit clearly.',
                      style: TextStyle(
                        color: AppColors.muted,
                        fontSize: 12,
                        height: 1.35,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Dismiss notice',
                    visualDensity: VisualDensity.compact,
                    onPressed:
                        () => setState(() => _showModelScopeNotice = false),
                    icon: Icon(Icons.close, color: AppColors.muted, size: 18),
                  ),
                ],
              ),
            ),
          ],
          if (widget.showImageTips) ...[
            SectionTitle(title: 'Photo tips'),
            _PhotoTipsRow(),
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
    return SizedBox.expand(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.cardAlt, AppColors.background],
          ),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned.fill(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(
                      color: AppColors.gold.withValues(alpha: 0.34),
                      width: 1.2,
                    ),
                  ),
                ),
              ),
            ),
            _ScanFrameCorner(
              top: 18,
              left: 18,
              topSide: true,
              leftSide: true,
            ),
            _ScanFrameCorner(
              top: 18,
              right: 18,
              topSide: true,
              leftSide: false,
            ),
            _ScanFrameCorner(
              bottom: 18,
              left: 18,
              topSide: false,
              leftSide: true,
            ),
            _ScanFrameCorner(
              bottom: 18,
              right: 18,
              topSide: false,
              leftSide: false,
            ),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    color: AppColors.gold.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.gold.withValues(alpha: 0.66),
                      width: 1.4,
                    ),
                  ),
                  child: Icon(
                    Icons.camera_alt_rounded,
                    color: AppColors.gold,
                    size: 28,
                  ),
                ),
                SizedBox(height: 13),
                Text(
                  'Frame one banana clearly',
                  style: TextStyle(
                    color: AppColors.text,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: 5),
                Text(
                  'Choose a photo or capture one',
                  style: TextStyle(color: AppColors.muted, fontSize: 12),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ScanFrameCorner extends StatelessWidget {
  const _ScanFrameCorner({
    this.top,
    this.bottom,
    this.left,
    this.right,
    required this.topSide,
    required this.leftSide,
  });

  final double? top;
  final double? bottom;
  final double? left;
  final double? right;
  final bool topSide;
  final bool leftSide;

  @override
  Widget build(BuildContext context) {
    final side = BorderSide(color: AppColors.gold, width: 2.5);
    return Positioned(
      top: top,
      bottom: bottom,
      left: left,
      right: right,
      child: Container(
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          border: Border(
            top: topSide ? side : BorderSide.none,
            bottom: topSide ? BorderSide.none : side,
            left: leftSide ? side : BorderSide.none,
            right: leftSide ? BorderSide.none : side,
          ),
        ),
      ),
    );
  }
}

class _PhotoTipsRow extends StatelessWidget {
  const _PhotoTipsRow();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _PhotoTip(icon: Icons.wb_sunny_outlined, label: 'Good light'),
        ),
        SizedBox(width: 8),
        Expanded(
          child: _PhotoTip(
            icon: Icons.center_focus_strong,
            label: 'Fill frame',
          ),
        ),
        SizedBox(width: 8),
        Expanded(
          child: _PhotoTip(icon: Icons.layers_clear, label: 'Plain background'),
        ),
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
      constraints: BoxConstraints(minHeight: 54),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 17, color: AppColors.freshGreen),
          SizedBox(height: 4),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: AppColors.muted, fontSize: 10),
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.pendingCount, required this.onOpenInbox});

  final int pendingCount;
  final VoidCallback onOpenInbox;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: AppColors.gold,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Icon(Icons.energy_savings_leaf, color: AppColors.background),
        ),
        SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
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
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.glassBorder, width: 1.3),
          ),
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              IconButton(
                tooltip:
                    pendingCount > 0 ? 'Inbox, $pendingCount waiting' : 'Inbox',
                onPressed: onOpenInbox,
                icon: Icon(Icons.notifications_none),
                color: AppColors.text,
                splashRadius: 22,
              ),
              if (pendingCount > 0)
                Positioned(
                  top: 5,
                  right: 5,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 1,
                    ),
                    constraints: const BoxConstraints(minWidth: 16),
                    decoration: BoxDecoration(
                      color: AppColors.gold,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '$pendingCount',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.background,
                        fontSize: 10,
                        height: 1.3,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _AnalysisOverlay extends StatelessWidget {
  const _AnalysisOverlay({required this.status});

  final String status;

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
                offset: Offset(0, 8),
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
                child: Padding(
                  padding: EdgeInsets.all(12),
                  child: CircularProgressIndicator(
                    strokeWidth: 3,
                    color: AppColors.gold,
                  ),
                ),
              ),
              SizedBox(height: 14),
              Text(
                'Identifying banana',
                style: TextStyle(
                  color: AppColors.text,
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                ),
              ),
              SizedBox(height: 5),
              Text(
                'Please keep the app open',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.muted, fontSize: 12),
              ),
              SizedBox(height: 16),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  minHeight: 5,
                  backgroundColor: AppColors.background,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    AppColors.freshGreen,
                  ),
                ),
              ),
              SizedBox(height: 12),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                child: Text(
                  status,
                  key: ValueKey(status),
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.mint, fontSize: 11),
                ),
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
          SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(color: color, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}
