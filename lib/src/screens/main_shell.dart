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
import 'dashboard_screen.dart';
import 'history_screen.dart';
import 'library_screen.dart';
import 'result_screen.dart';
import 'scan_screen.dart';
import 'settings_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key, required this.currentUser});

  final AppUser currentUser;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;
  int _scanSession = 0;
  late AppUser _currentUser;
  Uint8List? _selectedImageBytes;
  String? _selectedSource;
  ScanResult? _currentResult;
  bool _currentResultSaved = false;
  final ScanHistoryStore _historyStore = ScanHistoryStore();
  final AppPreferencesStore _preferencesStore = AppPreferencesStore();
  List<ScanResult> _scanHistory = [];
  AppPreferences _preferences = AppPreferences.defaults;
  bool _isLoadingHistory = true;

  @override
  void initState() {
    super.initState();
    _currentUser = widget.currentUser;
    _loadHistory();
    _loadPreferences();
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
    if (!mounted) return;
    setState(() => _preferences = value);
  }

  Future<void> _handleScanComplete(
    Uint8List imageBytes,
    String source,
    ScanResult result,
  ) async {
    final scannedAt = DateTime.now();
    final savedResult = ScanResult(
      variety: result.variety,
      confidence: result.confidence,
      dateLabel: _formatNow(scannedAt),
      source: source,
      verified: result.verified,
      imageThumbnailBase64: _createThumbnail(imageBytes),
    );

    setState(() {
      _selectedImageBytes = imageBytes;
      _selectedSource = source;
      _currentResult = savedResult;
      _currentResultSaved = false;
    });

    try {
      final scanResultId = await _historyStore.save(
        userId: _currentUser.id,
        scan: savedResult,
        scannedAt: scannedAt,
      );
      if (!mounted) return;
      final storedResult = savedResult.copyWith(scanResultId: scanResultId);
      setState(() {
        _currentResult = storedResult;
        _scanHistory.insert(0, storedResult);
        _currentResultSaved = true;
      });
    } catch (error) {
      debugPrint('Unable to save scan history: $error');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Result found, but it could not be saved to History.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }

    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ResultScreen(
          imageBytes: imageBytes,
          source: source,
          result: _currentResult,
          onSave: _saveCurrentResult,
          onScanAgain: () {
            Navigator.of(context).pop();
            _scanAnotherImage();
          },
          isSaved: _currentResultSaved,
          onConfirmationChanged: _confirmCurrentResult,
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
    setState(() => _index = value);
  }

  Future<void> _saveCurrentResult() async {
    final currentResult = _currentResult;
    if (_currentResultSaved || currentResult == null) return;

    final scannedAt = DateTime.now();
    final result = ScanResult(
      variety: currentResult.variety,
      confidence: currentResult.confidence,
      dateLabel: _formatNow(scannedAt),
      source: _selectedSource ?? 'Scan',
      verified: currentResult.verified,
      imageThumbnailBase64: _createThumbnail(_selectedImageBytes),
    );

    setState(() {
      _scanHistory.insert(0, result);
      _currentResultSaved = true;
    });
    await _historyStore.save(
      userId: _currentUser.id,
      scan: result,
      scannedAt: scannedAt,
    );
  }

  Future<void> _confirmCurrentResult(bool confirmed) async {
    final currentResult = _currentResult;
    final scanResultId = currentResult?.scanResultId;
    if (currentResult == null || scanResultId == null) return;

    await _historyStore.setConfirmation(
      scanResultId: scanResultId,
      confirmed: confirmed,
    );
    if (!mounted) return;
    final updatedResult = currentResult.copyWith(userConfirmed: confirmed);
    setState(() {
      _currentResult = updatedResult;
      final historyIndex = _scanHistory.indexWhere(
        (scan) => scan.scanResultId == scanResultId,
      );
      if (historyIndex != -1) {
        _scanHistory[historyIndex] = updatedResult;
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
      _currentResultSaved = false;
    });
    await _historyStore.clear(userId: _currentUser.id);
  }

  String _formatNow(DateTime now) {
    final hour = now.hour > 12 ? now.hour - 12 : (now.hour == 0 ? 12 : now.hour);
    final minute = now.minute.toString().padLeft(2, '0');
    final suffix = now.hour >= 12 ? 'PM' : 'AM';
    return 'Today, $hour:$minute $suffix';
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoadingHistory) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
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
      ),
      const LibraryScreen(),
      HistoryScreen(
        scans: _scanHistory,
        onClearHistory: _clearHistory,
      ),
      SettingsScreen(
        user: _currentUser,
        onUserChanged: _updateCurrentUser,
        preferences: _preferences,
        onPreferencesChanged: _updatePreferences,
      ),
    ];

    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: screens,
      ),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.card.withValues(alpha: 0.26),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.glassBorder, width: 1.2),
              ),
              child: NavigationBar(
                height: 68,
                selectedIndex: _index,
                onDestinationSelected: _selectDestination,
                backgroundColor: Colors.transparent,
                surfaceTintColor: AppColors.background,
                indicatorColor: AppColors.gold.withValues(alpha: 0.22),
                labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
                destinations: const [
                  NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Home'),
                  NavigationDestination(icon: Icon(Icons.camera_alt), label: 'Scan'),
                  NavigationDestination(icon: Icon(Icons.menu_book), label: 'Library'),
                  NavigationDestination(icon: Icon(Icons.history), label: 'History'),
                  NavigationDestination(icon: Icon(Icons.settings), label: 'Settings'),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
