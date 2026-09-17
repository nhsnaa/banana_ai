import 'package:shared_preferences/shared_preferences.dart';

class AppPreferences {
  const AppPreferences({
    required this.displayName,
    required this.showScanTips,
  });

  static const defaults = AppPreferences(
    displayName: 'FYP Tester',
    showScanTips: true,
  );

  final String displayName;
  final bool showScanTips;

  AppPreferences copyWith({String? displayName, bool? showScanTips}) {
    return AppPreferences(
      displayName: displayName ?? this.displayName,
      showScanTips: showScanTips ?? this.showScanTips,
    );
  }
}

class AppPreferencesStore {
  static const _displayNameKey = 'banana_ai_display_name';
  static const _showScanTipsKey = 'banana_ai_show_scan_tips';

  Future<AppPreferences> load() async {
    final preferences = await SharedPreferences.getInstance();
    return AppPreferences(
      displayName:
          preferences.getString(_displayNameKey) ?? AppPreferences.defaults.displayName,
      showScanTips:
          preferences.getBool(_showScanTipsKey) ?? AppPreferences.defaults.showScanTips,
    );
  }

  Future<void> save(AppPreferences value) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_displayNameKey, value.displayName);
    await preferences.setBool(_showScanTipsKey, value.showScanTips);
  }
}
