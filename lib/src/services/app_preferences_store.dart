// Defines and persists lightweight device preferences using SharedPreferences.
import 'package:shared_preferences/shared_preferences.dart';

class AppPreferences {
  const AppPreferences({
    required this.displayName,
    required this.showScanTips,
    required this.isLightMode,
  });

  static const defaults = AppPreferences(
    displayName: 'FYP Tester',
    showScanTips: true,
    isLightMode: false,
  );

  final String displayName;
  final bool showScanTips;
  final bool isLightMode;

  AppPreferences copyWith({String? displayName, bool? showScanTips, bool? isLightMode}) {
    return AppPreferences(
      displayName: displayName ?? this.displayName,
      showScanTips: showScanTips ?? this.showScanTips,
      isLightMode: isLightMode ?? this.isLightMode,
    );
  }
}

class AppPreferencesStore {
  static const _displayNameKey = 'banana_ai_display_name';
  static const _showScanTipsKey = 'banana_ai_show_scan_tips';
  static const _isLightModeKey = 'banana_ai_light_mode';
  static const _dataNoticeKey = 'banana_ai_data_notice_accepted';

  /// Whether the participant has read and accepted the data notice. Kept out of
  /// [AppPreferences] so the existing value object and its callers stay intact.
  Future<bool> hasAcceptedDataNotice() async {
    final preferences = await SharedPreferences.getInstance();
    return preferences.getBool(_dataNoticeKey) ?? false;
  }

  Future<void> acceptDataNotice() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool(_dataNoticeKey, true);
  }

  /// Used by withdrawal: the notice must be shown again before the next scan.
  Future<void> clearDataNotice() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove(_dataNoticeKey);
  }

  Future<AppPreferences> load() async {
    final preferences = await SharedPreferences.getInstance();
    return AppPreferences(
      displayName:
          preferences.getString(_displayNameKey) ?? AppPreferences.defaults.displayName,
      showScanTips:
          preferences.getBool(_showScanTipsKey) ?? AppPreferences.defaults.showScanTips,
      isLightMode:
          preferences.getBool(_isLightModeKey) ?? AppPreferences.defaults.isLightMode,
    );
  }

  Future<void> save(AppPreferences value) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_displayNameKey, value.displayName);
    await preferences.setBool(_showScanTipsKey, value.showScanTips);
    await preferences.setBool(_isLightModeKey, value.isLightMode);
  }
}
