// User profile, local app preferences, theme controls, and sign-out actions.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../models/app_user.dart';
import '../services/app_preferences_store.dart';
import '../services/activity_log_service.dart';
import '../services/data_withdrawal_service.dart';
import '../services/auth_service.dart';
import '../services/feedback_export_service.dart';
import '../services/scan_feedback_export_service.dart';
import '../theme/app_colors.dart';
import '../widgets/app_card.dart';
import 'data_notice_screen.dart';
import 'feedback_screen.dart';
import 'login_screen.dart';
import 'model_performance_screen.dart';

class SettingsScreen extends StatelessWidget {
  SettingsScreen({
    super.key,
    required this.user,
    required this.onUserChanged,
    required this.preferences,
    required this.onPreferencesChanged,
    required this.onThemeChanged,
  });

  final AppUser user;
  final ValueChanged<AppUser> onUserChanged;
  final AppPreferences preferences;
  final Future<void> Function(AppPreferences value) onPreferencesChanged;
  final ValueChanged<bool> onThemeChanged;
  final AuthService _authService = AuthService();
  final FeedbackExportService _feedbackExport = FeedbackExportService();
  final ScanFeedbackExportService _scanFeedbackExport =
      ScanFeedbackExportService();
  final DataWithdrawalService _withdrawal = DataWithdrawalService();
  final ActivityLogService _activity = ActivityLogService();
  final AppPreferencesStore _preferencesStore = AppPreferencesStore();
  late final Future<PackageInfo> _packageInfo = PackageInfo.fromPlatform();

  Future<void> _savePreferences(
    BuildContext context,
    AppPreferences value, {
    required String successMessage,
  }) async {
    try {
      await onPreferencesChanged(value);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(successMessage),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.cardAlt,
        ),
      );
    } catch (error) {
      debugPrint('Unable to save app preferences: $error');
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not save this preference. Please try again.'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  Future<void> _exportFeedback(BuildContext context) async {
    try {
      final count = await _feedbackExport.exportAndShare(userId: user.id);
      if (count > 0) unawaited(_activity.record(ActivityEvent.exportUsed, detail: {'kind': 'ratings'}));
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            count == 0
                ? 'No feedback has been submitted on this device yet.'
                : '$count feedback response(s) exported.',
          ),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.cardAlt,
        ),
      );
    } catch (error) {
      debugPrint('Unable to export feedback: $error');
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Could not export feedback data. Please try again.'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  Future<void> _exportScanFeedback(BuildContext context) async {
    try {
      final summary = await _scanFeedbackExport.exportAndShare(
        userId: user.id,
      );
      if (summary != null) {
        unawaited(
          _activity.record(
            ActivityEvent.exportUsed,
            detail: {'kind': 'scan_feedback'},
          ),
        );
      }
      if (!context.mounted) return;

      final rate = summary?.confirmedRate;
      final detail = summary == null
          ? 'No scan feedback has been recorded yet.'
          : '${summary.total} scan(s): ${summary.correct} correct, '
                '${summary.incorrect} incorrect, ${summary.unsure} not sure'
                '${rate == null ? '' : ' (${(rate * 100).round()}% confirmed)'}';

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(detail),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.cardAlt,
        ),
      );
    } catch (error) {
      debugPrint('Unable to export scan feedback: $error');
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not export scan feedback. Please try again.'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  Future<void> _exportActivity(BuildContext context) async {
    try {
      final count = await _activity.exportAndShare();
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            count == 0
                ? 'No activity has been recorded on this device yet.'
                : '$count event(s) exported.',
          ),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.cardAlt,
        ),
      );
    } catch (error) {
      debugPrint('Unable to export the activity log: $error');
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not export the activity log. Please try again.'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  Future<void> _withdrawData(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder:
          (dialogContext) => AlertDialog(
            backgroundColor: AppColors.card,
            title: const Text('Delete everything you contributed?'),
            content: const Text(
              'This removes your scans, your correct / incorrect answers and '
              'your app ratings from this device, and deletes the cloud copy. '
              'It cannot be undone.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.danger,
                ),
                child: const Text('Delete my data'),
              ),
            ],
          ),
    );
    if (confirmed != true || !context.mounted) return;

    try {
      final result = await _withdrawal.withdrawAll(userId: user.id);
      unawaited(_activity.record(ActivityEvent.withdrawalUsed));
      // The notice appears again before the next scan, because the agreement
      // was tied to data that no longer exists.
      await _preferencesStore.clearDataNotice();
      if (!context.mounted) return;

      final message =
          result.isComplete
              ? result.cloudDeleted > 0
                  ? 'Your data was deleted, including ${result.cloudDeleted} '
                        'cloud record(s).'
                  : 'Your data was deleted from this device.'
              : 'Deleted on this device, but the cloud copy could not be '
                    'removed. Please contact $dataNoticeContact.';

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          backgroundColor:
              result.isComplete ? AppColors.cardAlt : AppColors.danger,
        ),
      );
    } catch (error) {
      debugPrint('Withdrawal failed: $error');
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'The deletion stopped part-way, so some data may already be gone. '
            'Please try again.',
          ),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  Future<void> _editProfile(BuildContext context) async {
    final profile = await showDialog<_ProfileDraft>(
      context: context,
      builder: (_) => _EditProfileDialog(user: user),
    );

    if (!context.mounted) return;
    if (profile == null ||
        (profile.name.trim() == user.name &&
            profile.email.trim().toLowerCase() == user.email)) {
      return;
    }
    try {
      final updatedUser = await _authService.updateProfile(
        userId: user.id,
        name: profile.name,
        email: profile.email,
      );
      if (!context.mounted) return;
      onUserChanged(updatedUser);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Profile updated.'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.cardAlt,
        ),
      );
    } on AuthException catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.message),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.danger,
        ),
      );
    } catch (error) {
      debugPrint('Unable to update profile: $error');
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not update your profile. Please try again.'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder:
          (dialogContext) => AlertDialog(
            backgroundColor: AppColors.card,
            surfaceTintColor: Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            title: Text(
              'Log out?',
              style: TextStyle(
                color: AppColors.text,
                fontWeight: FontWeight.w900,
              ),
            ),
            content: Text(
              'Your saved scan history and preferences will remain on this device.',
              style: TextStyle(color: AppColors.muted, height: 1.4),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                style: FilledButton.styleFrom(
                  foregroundColor: AppColors.text,
                  backgroundColor: AppColors.danger,
                ),
                child: Text('Log Out'),
              ),
            ],
          ),
    );

    if (shouldLogout != true || !context.mounted) return;
    await _authService.signOut();
    if (!context.mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(
        builder: (_) => LoginScreen(onThemeChanged: onThemeChanged),
      ),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
        children: [
          Text(
            'Settings',
            style: TextStyle(
              color: AppColors.text,
              fontSize: 24,
              fontWeight: FontWeight.w900,
            ),
          ),
          SizedBox(height: 4),
          Text(
            'Profile, preferences, and app information',
            style: TextStyle(color: AppColors.muted),
          ),
          SizedBox(height: 18),
          AppCard(
            child: Row(
              children: [
                Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    color: AppColors.gold,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.person,
                    color: AppColors.background,
                    size: 32,
                  ),
                ),
                SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppColors.text,
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        user.email,
                        style: TextStyle(color: AppColors.muted),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Edit profile',
                  onPressed: () => _editProfile(context),
                  icon: Icon(Icons.edit_outlined),
                  color: AppColors.gold,
                ),
              ],
            ),
          ),
          SizedBox(height: 18),
          Text(
            'Preferences',
            style: TextStyle(
              color: AppColors.text,
              fontSize: 18,
              fontWeight: FontWeight.w900,
            ),
          ),
          SizedBox(height: 10),
          _SettingsTile(
            icon: Icons.lightbulb_outline,
            title: 'Show scan tips',
            subtitle: 'Display photo-quality tips on the Scan screen',
            trailing: Switch(
              value: preferences.showScanTips,
              onChanged:
                  (value) => _savePreferences(
                    context,
                    preferences.copyWith(showScanTips: value),
                    successMessage:
                        value
                            ? 'Scan tips turned on.'
                            : 'Scan tips turned off.',
                  ),
            ),
          ),
          _SettingsTile(
            icon:
                preferences.isLightMode
                    ? Icons.light_mode_outlined
                    : Icons.dark_mode_outlined,
            title: 'Light mode',
            subtitle: 'Use a light appearance across BananaID',
            trailing: Switch(
              value: preferences.isLightMode,
              onChanged:
                  (value) => _savePreferences(
                    context,
                    preferences.copyWith(isLightMode: value),
                    successMessage:
                        value
                            ? 'Light mode turned on.'
                            : 'Dark mode turned on.',
                  ),
            ),
          ),
          _SettingsTile(
            icon: Icons.storage_outlined,
            title: 'Local history',
            subtitle: 'Saved scans remain available on this device',
          ),
          _SettingsTile(
            icon: Icons.memory_outlined,
            title: 'AI model',
            subtitle: 'Model evaluation and dataset summary',
            onTap:
                () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => ModelPerformanceScreen(user: user),
                  ),
                ),
          ),
          _SettingsTile(
            icon: Icons.rate_review_outlined,
            title: 'Share feedback',
            subtitle: 'Rate your experience with BananaID',
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => FeedbackScreen(user: user),
                ),
              );
            },
          ),
          _SettingsTile(
            icon: Icons.ios_share,
            title: 'Export feedback data',
            subtitle: 'CSV of your ratings and comments on this device',
            onTap: () => _exportFeedback(context),
          ),
          _SettingsTile(
            icon: Icons.fact_check_outlined,
            title: 'Export scan feedback',
            subtitle: 'CSV of your correct / incorrect answers from each scan',
            onTap: () => _exportScanFeedback(context),
          ),
          _SettingsTile(
            icon: Icons.timeline_outlined,
            title: 'Export activity log',
            subtitle: 'Anonymous record of screens opened and scan timings',
            onTap: () => _exportActivity(context),
          ),
          _SettingsTile(
            icon: Icons.privacy_tip_outlined,
            title: 'Privacy and data',
            subtitle: 'What BananaID stores, and who can see it',
            onTap: () => showDataNotice(context, readOnly: true),
          ),
          _SettingsTile(
            icon: Icons.delete_forever_outlined,
            title: 'Withdraw and delete my data',
            subtitle: 'Removes your scans, answers and ratings',
            danger: true,
            onTap: () => _withdrawData(context),
          ),
          FutureBuilder<PackageInfo>(
            future: _packageInfo,
            builder: (context, snapshot) {
              final packageInfo = snapshot.data;
              final subtitle = switch (snapshot.connectionState) {
                ConnectionState.waiting => 'Reading installed version...',
                _ when packageInfo != null =>
                  'Version ${packageInfo.version} (build ${packageInfo.buildNumber})',
                _ => 'Installed version unavailable',
              };

              return _SettingsTile(
                icon: Icons.info_outline,
                title: 'App version',
                subtitle: subtitle,
                onTap: () => _showAppInformation(context),
              );
            },
          ),
          SizedBox(height: 18),
          Text(
            'About BananaID',
            style: TextStyle(
              color: AppColors.text,
              fontSize: 18,
              fontWeight: FontWeight.w900,
            ),
          ),
          SizedBox(height: 10),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'A Mobile-Based Artificial Intelligence System for Identifying Selected Malaysian Banana Varieties',
                  style: TextStyle(
                    color: AppColors.text,
                    fontWeight: FontWeight.w900,
                    height: 1.35,
                  ),
                ),
                SizedBox(height: 10),
                Text(
                  'BananaID supports image scanning, on-device classification, variety information, and local scan history.',
                  style: TextStyle(color: AppColors.muted, height: 1.45),
                ),
                SizedBox(height: 14),
                Text(
                  'UMK 2026 - Final Year Project',
                  style: TextStyle(
                    color: AppColors.gold,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 18),
          OutlinedButton.icon(
            onPressed: () => _confirmLogout(context),
            icon: Icon(Icons.logout),
            label: Text('Log Out'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
              foregroundColor: AppColors.gold,
              side: BorderSide(color: AppColors.border),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showAppInformation(BuildContext context) async {
    PackageInfo? packageInfo;
    try {
      packageInfo = await _packageInfo;
    } catch (error) {
      debugPrint('Unable to read installed app version: $error');
    }
    if (!context.mounted) return;

    final versionText =
        packageInfo == null
            ? 'Installed version unavailable'
            : 'Version ${packageInfo.version} (build ${packageInfo.buildNumber})';

    await showDialog<void>(
      context: context,
      builder:
          (dialogContext) => AlertDialog(
            backgroundColor: AppColors.card,
            surfaceTintColor: Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            title: Text(
              'BananaID',
              style: TextStyle(
                color: AppColors.text,
                fontWeight: FontWeight.w900,
              ),
            ),
            content: Text(
              '$versionText\nFinal Year Project prototype\n\nBuilt with Flutter, ResNet50 TensorFlow Lite, Gemini, Firebase, and local SQLite storage.',
              style: TextStyle(color: AppColors.muted, height: 1.45),
            ),
            actions: [
              FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                style: FilledButton.styleFrom(
                  foregroundColor: AppColors.background,
                  backgroundColor: AppColors.gold,
                ),
                child: Text('Close'),
              ),
            ],
          ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.trailing,
    this.onTap,
    this.danger = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  /// Destructive actions read in red, so they are not mistaken for a setting.
  final bool danger;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: onTap != null,
      child: GestureDetector(
        onTap: onTap,
        child: AppCard(
          margin: const EdgeInsets.only(bottom: 10),
          child: Row(
            children: [
              Icon(icon, color: danger ? AppColors.danger : AppColors.gold),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: danger ? AppColors.danger : AppColors.text,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(subtitle, style: TextStyle(color: AppColors.muted)),
                  ],
                ),
              ),
              if (trailing != null) trailing!,
              if (onTap != null && trailing == null)
                Icon(Icons.chevron_right, color: AppColors.muted),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileDraft {
  _ProfileDraft(this.name, this.email);

  final String name;
  final String email;
}

class _EditProfileDialog extends StatefulWidget {
  const _EditProfileDialog({required this.user});

  final AppUser user;

  @override
  State<_EditProfileDialog> createState() => _EditProfileDialogState();
}

class _EditProfileDialogState extends State<_EditProfileDialog> {
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.user.name);
    _emailController = TextEditingController(text: widget.user.email);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.card,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      title: Text(
        'Edit profile',
        style: TextStyle(color: AppColors.text, fontWeight: FontWeight.w900),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _nameController,
            autofocus: true,
            maxLength: 32,
            style: TextStyle(color: AppColors.text),
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(
              labelText: 'Display name',
              hintText: 'Enter your name',
              prefixIcon: Icon(Icons.person_outline),
            ),
          ),
          SizedBox(height: 10),
          TextField(
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            style: TextStyle(color: AppColors.text),
            decoration: InputDecoration(
              labelText: 'Email address',
              hintText: 'you@example.com',
              prefixIcon: Icon(Icons.mail_outline),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text('Cancel'),
        ),
        FilledButton(
          onPressed:
              () => Navigator.of(
                context,
              ).pop(_ProfileDraft(_nameController.text, _emailController.text)),
          style: FilledButton.styleFrom(
            foregroundColor: AppColors.background,
            backgroundColor: AppColors.gold,
          ),
          child: Text('Save'),
        ),
      ],
    );
  }
}
