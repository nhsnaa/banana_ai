import 'package:flutter/material.dart';

import '../models/app_user.dart';
import '../services/app_preferences_store.dart';
import '../services/auth_service.dart';
import '../theme/app_colors.dart';
import '../widgets/app_card.dart';
import 'feedback_screen.dart';
import 'login_screen.dart';

class SettingsScreen extends StatelessWidget {
  SettingsScreen({
    super.key,
    required this.user,
    required this.onUserChanged,
    required this.preferences,
    required this.onPreferencesChanged,
  });

  final AppUser user;
  final ValueChanged<AppUser> onUserChanged;
  final AppPreferences preferences;
  final Future<void> Function(AppPreferences value) onPreferencesChanged;
  final AuthService _authService = AuthService();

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
        const SnackBar(
          content: Text('Could not save this preference. Please try again.'),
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
        (profile.name.trim() == user.name && profile.email.trim().toLowerCase() == user.email)) {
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
        const SnackBar(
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
        const SnackBar(
          content: Text('Could not update your profile. Please try again.'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  Future<void> _showModelInformation(BuildContext context) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.card,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        title: const Row(
          children: [
            Icon(Icons.memory, color: AppColors.gold),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'AI model information',
                style: TextStyle(color: AppColors.text, fontWeight: FontWeight.w900),
              ),
            ),
          ],
        ),
        content: const Text(
          'BananaID uses a MobileNetV2 TensorFlow Lite model on this device. It identifies five selected Malaysian banana varieties from fruit images. Results below 70% should be treated as possible matches and scanned again with a clearer photo.',
          style: TextStyle(color: AppColors.muted, height: 1.45),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            style: FilledButton.styleFrom(
              foregroundColor: AppColors.background,
              backgroundColor: AppColors.gold,
            ),
            child: const Text('Got it'),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.card,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        title: const Text(
          'Log out?',
          style: TextStyle(color: AppColors.text, fontWeight: FontWeight.w900),
        ),
        content: const Text(
          'Your saved scan history and preferences will remain on this device.',
          style: TextStyle(color: AppColors.muted, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              foregroundColor: AppColors.text,
              backgroundColor: AppColors.danger,
            ),
            child: const Text('Log Out'),
          ),
        ],
      ),
    );

    if (shouldLogout != true || !context.mounted) return;
    await _authService.signOut();
    if (!context.mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
        children: [
          const Text(
            'Settings',
            style: TextStyle(
              color: AppColors.text,
              fontSize: 24,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Profile, preferences, and app information',
            style: TextStyle(color: AppColors.muted),
          ),
          const SizedBox(height: 18),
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
                  child: const Icon(Icons.person, color: AppColors.background, size: 32),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.text,
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(user.email, style: const TextStyle(color: AppColors.muted)),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Edit profile',
                  onPressed: () => _editProfile(context),
                  icon: const Icon(Icons.edit_outlined),
                  color: AppColors.gold,
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'Preferences',
            style: TextStyle(
              color: AppColors.text,
              fontSize: 18,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 10),
          _SettingsTile(
            icon: Icons.lightbulb_outline,
            title: 'Show scan tips',
            subtitle: 'Display photo-quality tips on the Scan screen',
            trailing: Switch(
              value: preferences.showScanTips,
              onChanged: (value) => _savePreferences(
                context,
                preferences.copyWith(showScanTips: value),
                successMessage: value ? 'Scan tips turned on.' : 'Scan tips turned off.',
              ),
            ),
          ),
          const _SettingsTile(
            icon: Icons.storage_outlined,
            title: 'Local history',
            subtitle: 'Saved scans remain available on this device',
          ),
          _SettingsTile(
            icon: Icons.memory_outlined,
            title: 'AI model',
            subtitle: 'MobileNetV2 TensorFlow Lite classifier',
            onTap: () => _showModelInformation(context),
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
            icon: Icons.info_outline,
            title: 'App version',
            subtitle: 'BananaID 1.0.0 - FYP prototype',
            onTap: () => _showAppInformation(context),
          ),
          const SizedBox(height: 18),
          const Text(
            'About BananaID',
            style: TextStyle(
              color: AppColors.text,
              fontSize: 18,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 10),
          const AppCard(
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
                  style: TextStyle(color: AppColors.gold, fontWeight: FontWeight.w800),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          OutlinedButton.icon(
            onPressed: () => _confirmLogout(context),
            icon: const Icon(Icons.logout),
            label: const Text('Log Out'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
              foregroundColor: AppColors.gold,
              side: const BorderSide(color: AppColors.border),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showAppInformation(BuildContext context) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.card,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        title: const Text(
          'BananaID',
          style: TextStyle(color: AppColors.text, fontWeight: FontWeight.w900),
        ),
        content: const Text(
          'Version 1.0.0\nFinal Year Project prototype\n\nBuilt with Flutter, MobileNetV2 TensorFlow Lite, and local SQLite storage.',
          style: TextStyle(color: AppColors.muted, height: 1.45),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            style: FilledButton.styleFrom(
              foregroundColor: AppColors.background,
              backgroundColor: AppColors.gold,
            ),
            child: const Text('Close'),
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
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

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
              Icon(icon, color: AppColors.gold),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: AppColors.text,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(subtitle, style: const TextStyle(color: AppColors.muted)),
                  ],
                ),
              ),
              if (trailing != null) trailing!,
              if (onTap != null && trailing == null)
                const Icon(Icons.chevron_right, color: AppColors.muted),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileDraft {
  const _ProfileDraft(this.name, this.email);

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
      title: const Text(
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
            style: const TextStyle(color: AppColors.text),
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Display name',
              hintText: 'Enter your name',
              prefixIcon: Icon(Icons.person_outline),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            style: const TextStyle(color: AppColors.text),
            decoration: const InputDecoration(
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
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(
            _ProfileDraft(_nameController.text, _emailController.text),
          ),
          style: FilledButton.styleFrom(
            foregroundColor: AppColors.background,
            backgroundColor: AppColors.gold,
          ),
          child: const Text('Save'),
        ),
      ],
    );
  }
}
