import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;

import '../models/app_user.dart';
import '../models/banana_variety.dart';
import '../theme/app_colors.dart';
import '../services/app_preferences_store.dart';
import '../services/scan_history_store.dart';
import 'about_screen.dart';
import 'dashboard_screen.dart';
import 'history_screen.dart';
import 'library_screen.dart';
import 'result_screen.dart';
import 'scan_screen.dart';
import 'settings_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({
    super.key,
    required this.currentUser,
    required this.onThemeChanged,
  });

  final AppUser currentUser;
  final ValueChanged<bool> onThemeChanged;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;
  int _scanSession = 0;
  late final PageController _pageController;
  late AppUser _currentUser;
  Uint8List? _selectedImageBytes;
  String? _selectedSource;
  ScanResult? _currentResult;
  final ScanHistoryStore _historyStore = ScanHistoryStore();
  final AppPreferencesStore _preferencesStore = AppPreferencesStore();
  List<ScanResult> _scanHistory = [];
  AppPreferences _preferences = AppPreferences.defaults;
  bool _isLoadingHistory = true;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: _index);
    _currentUser = widget.currentUser;
    _loadHistory();
    _loadPreferences();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _updateCurrentUser(AppUser user) {
    setState(() => _currentUser = user);
  }

  Future<void> _loadHistory() async {
    final scans = await _historyStore.load(userId: _currentUser.id);
    if (!mounted) return;
    setState(() {
      _scanHistory = scans;
      _isLoadingHistory = false;
    });
  }

  Future<void> _loadPreferences() async {
    final preferences = await _preferencesStore.load();
    if (!mounted) return;
    setState(() => _preferences = preferences);
  }

  Future<void> _updatePreferences(AppPreferences value) async {
    await _preferencesStore.save(value);
    widget.onThemeChanged(value.isLightMode);
    if (!mounted) return;
    setState(() => _preferences = value);
  }

  Future<void> _handleScanComplete(
    Uint8List imageBytes,
    String source,
    ScanResult result,
  ) async {
    final scannedAt = DateTime.now();
    int? savedScanResultId;
    final savedResult = ScanResult(
      variety: result.variety,
      confidence: result.confidence,
      dateLabel: _formatNow(scannedAt),
      source: source,
      verified: result.verified,
      imageThumbnailBase64: _createThumbnail(imageBytes),
      alternatives: result.alternatives,
      hasCompleteTopThree: result.hasCompleteTopThree,
    );

    setState(() {
      _selectedImageBytes = imageBytes;
      _selectedSource = source;
      _currentResult = savedResult;
    });

    try {
      final scanResultId = await _historyStore.save(
        userId: _currentUser.id,
        scan: savedResult,
        scannedAt: scannedAt,
      );
      savedScanResultId = scanResultId;
      if (!mounted) return;
      final storedResult = savedResult.copyWith(scanResultId: scanResultId);
      setState(() {
        _currentResult = storedResult;
        _scanHistory.insert(0, storedResult);
      });
    } catch (error) {
      debugPrint('Unable to save scan history: $error');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Result found, but it could not be saved to History.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }

    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder:
            (_) => ResultScreen(
              imageBytes: imageBytes,
              source: source,
              result: _currentResult,
              onScanAgain: () {
                Navigator.of(context).pop();
                _scanAnotherImage();
              },
              onFeedbackChanged:
                  (status) => _updateScanFeedback(savedScanResultId, status),
            ),
      ),
    );
  }

  void _scanAnotherImage() {
    setState(() {
      _scanSession++;
      _index = 1;
    });
  }

  void _selectDestination(int value) {
    if (value == _index) return;

    setState(() => _index = value);
    _pageController.animateToPage(
      value,
      duration: Duration(milliseconds: 280),
      curve: Curves.easeInOutCubicEmphasized,
    );
  }

  Future<void> _updateScanFeedback(
    int? scanResultId,
    ScanFeedbackStatus status,
  ) async {
    if (scanResultId == null) return;
    await _historyStore.setFeedbackStatus(
      scanResultId: scanResultId,
      status: status,
    );
    if (!mounted) return;
    setState(() {
      if (_currentResult?.scanResultId == scanResultId) {
        _currentResult = _currentResult!.copyWith(feedbackStatus: status);
      }
      final historyIndex = _scanHistory.indexWhere(
        (scan) => scan.scanResultId == scanResultId,
      );
      if (historyIndex != -1) {
        _scanHistory[historyIndex] = _scanHistory[historyIndex].copyWith(
          feedbackStatus: status,
        );
      }
    });
  }

  String? _createThumbnail(Uint8List? imageBytes) {
    if (imageBytes == null) return null;

    final image = img.decodeImage(imageBytes);
    if (image == null) return null;

    final thumbnail = img.copyResize(image, width: 240);
    return base64Encode(img.encodeJpg(thumbnail, quality: 72));
  }

  Future<void> _clearHistory() async {
    setState(() {
      _scanHistory = [];
    });
    await _historyStore.clear(userId: _currentUser.id);
  }

  Future<void> _deleteHistoryScan(ScanResult scan) async {
    final scanResultId = scan.scanResultId;
    if (scanResultId == null) return;

    await _historyStore.delete(
      userId: _currentUser.id,
      scanResultId: scanResultId,
    );
    if (!mounted) return;
    setState(() {
      _scanHistory.removeWhere((item) => item.scanResultId == scanResultId);
    });
  }

  String _formatNow(DateTime now) {
    final hour =
        now.hour > 12 ? now.hour - 12 : (now.hour == 0 ? 12 : now.hour);
    final minute = now.minute.toString().padLeft(2, '0');
    final suffix = now.hour >= 12 ? 'PM' : 'AM';
    return 'Today, $hour:$minute $suffix';
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoadingHistory) {
      return Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final screens = [
      DashboardScreen(
        user: _currentUser,
        scans: _scanHistory,
        onStartScan: () => _selectDestination(1),
        onOpenHistory: () => _selectDestination(3),
        onOpenLibrary: () => _selectDestination(2),
        onOpenAbout: () {
          Navigator.of(
            context,
          ).push(MaterialPageRoute<void>(builder: (_) => AboutScreen()));
        },
      ),
      ScanScreen(
        key: ValueKey(_scanSession),
        onScanComplete: _handleScanComplete,
        showImageTips: _preferences.showScanTips,
      ),
      LibraryScreen(),
      HistoryScreen(
        scans: _scanHistory,
        onClearHistory: _clearHistory,
        onDeleteScan: _deleteHistoryScan,
        onFeedbackChanged:
            (scan, status) => _updateScanFeedback(scan.scanResultId, status),
      ),
      SettingsScreen(
        user: _currentUser,
        onUserChanged: _updateCurrentUser,
        preferences: _preferences,
        onPreferencesChanged: _updatePreferences,
        onThemeChanged: widget.onThemeChanged,
      ),
    ];

    return Scaffold(
      body: PageView(
        controller: _pageController,
        physics: NeverScrollableScrollPhysics(),
        onPageChanged: (value) {
          if (_index != value) {
            setState(() => _index = value);
          }
        },
        children:
            screens.asMap().entries.map((entry) {
              return _AnimatedTabPage(
                pageController: _pageController,
                pageIndex: entry.key,
                child: entry.value,
              );
            }).toList(),
      ),
      bottomNavigationBar: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.background.withValues(alpha: 0.92),
              border: Border(top: BorderSide(color: AppColors.border)),
            ),
            child: NavigationBar(
              height: 68,
              selectedIndex: _index,
              onDestinationSelected: _selectDestination,
              backgroundColor: Colors.transparent,
              surfaceTintColor: Colors.transparent,
              indicatorColor: AppColors.gold.withValues(alpha: 0.22),
              labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
              destinations: [
                NavigationDestination(
                  icon: Icon(Icons.home_outlined),
                  label: 'Home',
                ),
                NavigationDestination(
                  icon: Icon(Icons.camera_alt),
                  label: 'Scan',
                ),
                NavigationDestination(
                  icon: Icon(Icons.menu_book),
                  label: 'Library',
                ),
                NavigationDestination(
                  icon: Icon(Icons.history),
                  label: 'History',
                ),
                NavigationDestination(
                  icon: Icon(Icons.settings),
                  label: 'Settings',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _KeepAlivePage extends StatefulWidget {
  const _KeepAlivePage({required this.child});

  final Widget child;

  @override
  State<_KeepAlivePage> createState() => _KeepAlivePageState();
}

class _AnimatedTabPage extends StatelessWidget {
  const _AnimatedTabPage({
    required this.pageController,
    required this.pageIndex,
    required this.child,
  });

  final PageController pageController;
  final int pageIndex;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: pageController,
      child: _KeepAlivePage(child: child),
      builder: (context, child) {
        final page =
            pageController.hasClients
                ? (pageController.page ?? pageController.initialPage.toDouble())
                : pageController.initialPage.toDouble();
        final distance = (page - pageIndex).abs().clamp(0.0, 1.0);

        return Opacity(
          opacity: 1 - (distance * 0.18),
          child: Transform.translate(
            offset: Offset(0, distance * 8),
            child: child,
          ),
        );
      },
    );
  }
}

class _KeepAlivePageState extends State<_KeepAlivePage>
    with AutomaticKeepAliveClientMixin<_KeepAlivePage> {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}
