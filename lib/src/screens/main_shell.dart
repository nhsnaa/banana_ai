// Coordinates the main tabs, scan-result lifecycle, local history, Firestore
// sync, network status, and updates shared between screens.
import 'dart:async';
import 'dart:convert';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:image/image.dart' as img;

import '../models/app_user.dart';
import '../models/banana_variety.dart';
import '../theme/app_colors.dart';
import '../services/activity_log_service.dart';
import '../services/app_preferences_store.dart';
import '../services/scan_history_store.dart';
import '../services/scan_cloud_sync_service.dart';
import 'dashboard_screen.dart';
import 'history_screen.dart';
import 'library_screen.dart';
import 'result_screen.dart';
import 'scan_screen.dart';
import 'settings_screen.dart';

enum _NetworkStatus { checking, offline, internetUnverified, online, unknown }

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

class _MainShellState extends State<MainShell> with WidgetsBindingObserver {
  int _index = 0;
  int _scanSession = 0;
  late final PageController _pageController;
  late AppUser _currentUser;
  ScanResult? _currentResult;
  final ScanHistoryStore _historyStore = ScanHistoryStore();
  final ActivityLogService _activity = ActivityLogService();
  ScanCloudSyncService? _cloudSync;
  final AppPreferencesStore _preferencesStore = AppPreferencesStore();
  List<ScanResult> _scanHistory = [];
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;
  _NetworkStatus _networkStatus = _NetworkStatus.checking;
  int _networkCheckId = 0;
  AppPreferences _preferences = AppPreferences.defaults;
  bool _isLoadingHistory = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _pageController = PageController(initialPage: _index);
    _currentUser = widget.currentUser;
    _loadHistory();
    _loadPreferences();
    _loadConnectivity();
    _connectivitySubscription = Connectivity().onConnectivityChanged.listen(
      (results) => unawaited(_updateNetworkStatus(results)),
      onError: (Object error) {
        debugPrint('Connectivity update failed: $error');
        _setNetworkStatus(_NetworkStatus.unknown);
      },
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pageController.dispose();
    _connectivitySubscription?.cancel();
    unawaited(_cloudSync?.dispose());
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _loadConnectivity();
  }

  Future<void> _loadConnectivity() async {
    final checkId = ++_networkCheckId;
    _setNetworkStatus(_NetworkStatus.checking);
    try {
      final results = await Connectivity().checkConnectivity();
      if (!mounted || checkId != _networkCheckId) return;
      await _probeInternet(results, checkId);
    } catch (error) {
      if (checkId != _networkCheckId) return;
      debugPrint('Unable to check network connection: $error');
      _setNetworkStatus(_NetworkStatus.unknown);
    }
  }

  Future<void> _updateNetworkStatus(List<ConnectivityResult> results) async {
    final checkId = ++_networkCheckId;
    await _probeInternet(results, checkId);
  }

  Future<void> _probeInternet(
    List<ConnectivityResult> results,
    int checkId,
  ) async {
    final hasNetwork =
        results.isNotEmpty && !results.contains(ConnectivityResult.none);
    if (!hasNetwork) {
      _setNetworkStatus(_NetworkStatus.offline);
      return;
    }

    _setNetworkStatus(_NetworkStatus.checking);
    var status = _NetworkStatus.internetUnverified;
    try {
      // A Wi-Fi or mobile link alone does not prove that internet is reachable.
      final response = await http
          .get(Uri.https('connectivitycheck.gstatic.com', 'generate_204'))
          .timeout(const Duration(seconds: 4));
      if (response.statusCode == 204) status = _NetworkStatus.online;
    } catch (error) {
      debugPrint('Could not verify internet access: $error');
    }

    if (!mounted || checkId != _networkCheckId) return;
    setState(() => _networkStatus = status);
  }

  void _setNetworkStatus(_NetworkStatus status) {
    if (!mounted) return;
    setState(() => _networkStatus = status);
  }

  void _updateCurrentUser(AppUser user) {
    setState(() => _currentUser = user);
  }

  Future<void> _loadHistory() async {
    // Read local history first so existing scans show without network access.
    final scans = await _historyStore.load(userId: _currentUser.id);
    if (!mounted) return;
    setState(() {
      _scanHistory = scans;
      _isLoadingHistory = false;
    });
    _startCloudSync();
  }

  void _startCloudSync() {
    // Start the signed-in user's Firestore listener after local history loads.
    final firebaseUid = FirebaseAuth.instance.currentUser?.uid;
    if (firebaseUid == null || _cloudSync != null) return;

    final sync = ScanCloudSyncService(
      userId: firebaseUid,
      localUserId: _currentUser.id,
      historyStore: _historyStore,
      onHistoryChanged: () async {
        final scans = await _historyStore.load(userId: _currentUser.id);
        if (!mounted) return;
        setState(() => _scanHistory = scans);
      },
    );
    _cloudSync = sync;
    sync.start();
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
    // Create local history, update the visible result, then queue cloud sync.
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
      geminiInsight: result.geminiInsight,
      modelPredictionLabel: result.modelPredictionLabel,
      modelPredictionConfidence: result.modelPredictionConfidence,
      geminiStatus: result.geminiStatus,
    );
    final cloudId = _cloudSync?.createScanId();

    setState(() {
      _currentResult = savedResult;
    });

    try {
      final scanResultId = await _historyStore.save(
        userId: _currentUser.id,
        cloudId: cloudId,
        scan: savedResult,
        scannedAt: scannedAt,
      );
      savedScanResultId = scanResultId;
      if (!mounted) return;
      final storedResult = savedResult.copyWith(
        scanResultId: scanResultId,
        cloudId: cloudId,
      );
      setState(() {
        _currentResult = storedResult;
        _scanHistory.insert(0, storedResult);
      });
      if (cloudId != null) {
        _cloudSync?.uploadScan(
          cloudId: cloudId,
          scan: storedResult,
          scannedAt: scannedAt,
        );
      }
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
                  (status, correctedLabel) => _updateScanFeedback(
                    savedScanResultId,
                    status,
                    correctedLabel,
                  ),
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

    // A light tap, the way an iOS tab bar answers a touch.
    HapticFeedback.selectionClick();
    if (value == 3) {
      unawaited(_activity.record(ActivityEvent.historyOpened));
    }
    setState(() => _index = value);
    // Jump instead of animating: a 280ms page slide paints two full screens per
    // frame (both with gradients and images), which dropped frames on mid-range
    // phones. Tab switches now land instantly, iOS style.
    _pageController.jumpToPage(value);
  }

  Future<void> _updateScanFeedback(
    int? scanResultId,
    ScanFeedbackStatus status,
    String? correctedLabel,
  ) async {
    // Persist the user's answer locally and mirror the updated record to cloud.
    if (scanResultId == null) return;
    unawaited(
      _activity.record(
        ActivityEvent.feedbackAnswered,
        detail: {
          'status': status.name,
          'has_correction': correctedLabel != null,
        },
      ),
    );
    await _historyStore.setFeedbackStatus(
      scanResultId: scanResultId,
      status: status,
      correctedLabel: correctedLabel,
    );
    await _cloudSync?.syncLocalResult(scanResultId);
    if (!mounted) return;
    setState(() {
      if (_currentResult?.scanResultId == scanResultId) {
        _currentResult = _currentResult!.copyWith(
          feedbackStatus: status,
          correctedLabel: correctedLabel,
          clearCorrectedLabel: status != ScanFeedbackStatus.incorrect,
        );
      }
      final historyIndex = _scanHistory.indexWhere(
        (scan) => scan.scanResultId == scanResultId,
      );
      if (historyIndex != -1) {
        _scanHistory[historyIndex] = _scanHistory[historyIndex].copyWith(
          feedbackStatus: status,
          correctedLabel: correctedLabel,
          clearCorrectedLabel: status != ScanFeedbackStatus.incorrect,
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
    final cloudIds = await _historyStore.cloudIds(userId: _currentUser.id);
    _cloudSync?.deleteScans(cloudIds);
    setState(() {
      _scanHistory = [];
    });
    await _historyStore.clear(userId: _currentUser.id);
  }

  Future<void> _deleteHistoryScan(ScanResult scan) async {
    final scanResultId = scan.scanResultId;
    if (scanResultId == null) return;
    final cloudId = scan.cloudId;
    if (cloudId != null) _cloudSync?.deleteScans([cloudId]);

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
      ),
      ScanScreen(
        key: ValueKey(_scanSession),
        onScanComplete: _handleScanComplete,
        showImageTips: _preferences.showScanTips,
        userId: _currentUser.id,
        onOpenHistory: () => _selectDestination(3),
      ),
      LibraryScreen(),
      HistoryScreen(
        scans: _scanHistory,
        onClearHistory: _clearHistory,
        onDeleteScan: _deleteHistoryScan,
        onStartScan: () => _selectDestination(1),
        onFeedbackChanged:
            (scan, status, correctedLabel) =>
                _updateScanFeedback(scan.scanResultId, status, correctedLabel),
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
      body: Column(
        children: [
          SafeArea(
            bottom: false,
            child: _NetworkStatusStrip(status: _networkStatus),
          ),
          Expanded(
            child: MediaQuery.removePadding(
              context: context,
              removeTop: true,
              child: PageView(
                controller: _pageController,
                physics: NeverScrollableScrollPhysics(),
                onPageChanged: (value) {
                  if (_index != value) {
                    setState(() => _index = value);
                  }
                },
                children:
                    screens
                        .map((screen) => _KeepAlivePage(child: screen))
                        .toList(),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
        child: DecoratedBox(
          decoration: const BoxDecoration(),
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.background.withValues(alpha: 0.97),
            ),
            child: SafeArea(
              top: false,
              child: SizedBox(
                height: 56,
                child: Row(
                  children: [
                    _BottomNavigationItem(
                      icon: Icons.home_outlined,
                      label: 'Home',
                      selected: _index == 0,
                      onTap: () => _selectDestination(0),
                    ),
                    _BottomNavigationItem(
                      icon: Icons.camera_alt,
                      label: 'Scan',
                      selected: _index == 1,
                      onTap: () => _selectDestination(1),
                    ),
                    _BottomNavigationItem(
                      icon: Icons.menu_book,
                      label: 'Library',
                      selected: _index == 2,
                      onTap: () => _selectDestination(2),
                    ),
                    _BottomNavigationItem(
                      icon: Icons.history,
                      label: 'History',
                      selected: _index == 3,
                      onTap: () => _selectDestination(3),
                    ),
                    _BottomNavigationItem(
                      icon: Icons.settings,
                      label: 'Settings',
                      selected: _index == 4,
                      onTap: () => _selectDestination(4),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BottomNavigationItem extends StatelessWidget {
  const _BottomNavigationItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: SizedBox.expand(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  width: selected ? 48 : 40,
                  height: 28,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color:
                        selected
                            ? AppColors.gold.withValues(alpha: 0.18)
                            : Colors.transparent,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: AnimatedScale(
                    scale: selected ? 1.06 : 1,
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    child: Icon(
                      icon,
                      size: 24,
                      color: selected ? AppColors.gold : AppColors.muted,
                    ),
                  ),
                ),
                const SizedBox(height: 3),
                AnimatedDefaultTextStyle(
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOut,
                  style: TextStyle(
                    color: selected ? AppColors.text : AppColors.muted,
                    fontSize: 11,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  ),
                  child: Text(label),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NetworkStatusStrip extends StatelessWidget {
  const _NetworkStatusStrip({required this.status});

  final _NetworkStatus status;

  @override
  Widget build(BuildContext context) {
    final color = switch (status) {
      _NetworkStatus.online => AppColors.freshGreen,
      _NetworkStatus.internetUnverified => AppColors.gold,
      _NetworkStatus.offline => AppColors.muted,
      _NetworkStatus.checking => AppColors.muted,
      _NetworkStatus.unknown => AppColors.muted,
    };
    final icon = switch (status) {
      _NetworkStatus.online => Icons.wifi_rounded,
      _NetworkStatus.offline => Icons.wifi_off_rounded,
      _NetworkStatus.internetUnverified => Icons.cloud_off_outlined,
      _NetworkStatus.checking => Icons.sync_rounded,
      _NetworkStatus.unknown => Icons.help_outline_rounded,
    };
    final label = switch (status) {
      _NetworkStatus.online => 'Internet available',
      _NetworkStatus.offline => 'Offline - local history available',
      _NetworkStatus.internetUnverified => 'Internet access not verified',
      _NetworkStatus.checking => 'Checking internet...',
      _NetworkStatus.unknown => 'Connection status unavailable',
    };
    return Container(
      height: 30,
      width: double.infinity,
      color: AppColors.background,
      alignment: Alignment.center,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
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

class _KeepAlivePageState extends State<_KeepAlivePage>
    with AutomaticKeepAliveClientMixin<_KeepAlivePage> {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    // Each tab paints into its own layer, so switching tabs does not force the
    // incoming screen to re-rasterise its neighbours.
    return RepaintBoundary(child: widget.child);
  }
}
