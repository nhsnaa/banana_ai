import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;

import '../models/banana_variety.dart';
import '../theme/app_colors.dart';
import '../services/app_preferences_store.dart';
import '../services/scan_history_store.dart';
import 'history_screen.dart';
import 'library_screen.dart';
import 'result_screen.dart';
import 'scan_screen.dart';
import 'settings_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;
  int _scanSession = 0;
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
    _loadHistory();
    _loadPreferences();
  }

  Future<void> _loadHistory() async {
    final scans = await _historyStore.load();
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
    setState(() => _preferences = value);
    await _preferencesStore.save(value);
  }

  void _handleScanComplete(
    Uint8List imageBytes,
    String source,
    ScanResult result,
  ) {
    setState(() {
      _selectedImageBytes = imageBytes;
      _selectedSource = source;
      _currentResult = result;
      _currentResultSaved = false;
      _index = 1;
    });
  }

  void _scanAnotherImage() {
    setState(() {
      _scanSession++;
      _index = 0;
    });
  }

  void _selectDestination(int value) {
    if (value == 1 && _currentResult == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Scan a banana image first to view a result.'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.cardAlt,
        ),
      );
      return;
    }

    setState(() => _index = value);
  }

  Future<void> _saveCurrentResult() async {
    final currentResult = _currentResult;
    if (_currentResultSaved || currentResult == null) return;

    final result = ScanResult(
      variety: currentResult.variety,
      confidence: currentResult.confidence,
      dateLabel: _formatNow(),
      source: _selectedSource ?? 'Scan',
      verified: currentResult.verified,
      imageThumbnailBase64: _createThumbnail(_selectedImageBytes),
    );

    setState(() {
      _scanHistory.insert(0, result);
      _currentResultSaved = true;
    });
    await _historyStore.save(_scanHistory);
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
    await _historyStore.clear();
  }

  String _formatNow() {
    final now = DateTime.now();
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
      ScanScreen(
        key: ValueKey(_scanSession),
        onScanComplete: _handleScanComplete,
        showImageTips: _preferences.showScanTips,
      ),
      ResultScreen(
        imageBytes: _selectedImageBytes,
        source: _selectedSource,
        result: _currentResult,
        onSave: _saveCurrentResult,
        onScanAgain: _scanAnotherImage,
        isSaved: _currentResultSaved,
      ),
      const LibraryScreen(),
      HistoryScreen(
        scans: _scanHistory,
        onClearHistory: _clearHistory,
      ),
      SettingsScreen(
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
        padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(30),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.card.withValues(alpha: 0.26),
                borderRadius: BorderRadius.circular(30),
                border: Border.all(color: AppColors.glassBorder, width: 1.2),
              ),
              child: NavigationBar(
                selectedIndex: _index,
                onDestinationSelected: _selectDestination,
                backgroundColor: Colors.transparent,
                surfaceTintColor: AppColors.background,
                indicatorColor: AppColors.gold.withValues(alpha: 0.22),
                labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
                destinations: const [
                  NavigationDestination(icon: Icon(Icons.camera_alt), label: 'Scan'),
                  NavigationDestination(icon: Icon(Icons.analytics), label: 'Result'),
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
