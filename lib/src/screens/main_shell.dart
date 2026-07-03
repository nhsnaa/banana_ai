import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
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
  Uint8List? _selectedImageBytes;
  String? _selectedSource;

  void _handleScanComplete(Uint8List imageBytes, String source) {
    setState(() {
      _selectedImageBytes = imageBytes;
      _selectedSource = source;
      _index = 1;
    });
  }

  @override
  Widget build(BuildContext context) {
    final screens = [
      ScanScreen(onScanComplete: _handleScanComplete),
      ResultScreen(
        imageBytes: _selectedImageBytes,
        source: _selectedSource,
      ),
      const LibraryScreen(),
      const HistoryScreen(),
      const SettingsScreen(),
    ];

    return Scaffold(
      body: screens[_index],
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
                onDestinationSelected: (value) => setState(() => _index = value),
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
