// The data notice a participant must accept before their first scan.
//
// The app collects a name, an email, photos of fruit, per-scan correctness
// answers and usability ratings, and copies them to the project's Firebase
// project. Nobody can give informed consent to that without being told, so the
// first scan is gated behind this screen and the acceptance is recorded locally.
//
// The same widget is reused read-only from Settings, so the text a participant
// accepted and the text they can re-read later cannot drift apart.
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Change this before submitting. The examiner and participants both need a way
/// to ask for deletion.
const String dataNoticeContact = 'qeyalexand@gmail.com';

/// Opens the notice and resolves to true only when the reader accepts.
Future<bool> showDataNotice(
  BuildContext context, {
  bool readOnly = false,
}) async {
  final accepted = await Navigator.of(context).push<bool>(
    MaterialPageRoute<bool>(
      fullscreenDialog: true,
      builder: (_) => DataNoticeScreen(readOnly: readOnly),
    ),
  );
  return accepted ?? false;
}

class DataNoticeScreen extends StatelessWidget {
  const DataNoticeScreen({super.key, this.readOnly = false});

  /// Read-only mode is the Settings view: no consent buttons, just the text.
  final bool readOnly;

  static final List<(IconData, Color, String, String)> _sections = [
    (
      Icons.folder_open_outlined,
      AppColors.blue,
      'What BananaID collects',
      'Your name and email, used to sign in. The photo you scan and the '
          'identification the app returns. Your answer to "was this correct?", '
          'including a corrected variety if you suggest one. Your ratings of the '
          'app, if you choose to submit them. An anonymous record of what the app '
          'did — which screens were opened and how long a scan took — stored '
          'against a random install id, never your name or account.',
    ),
    (
      Icons.cloud_outlined,
      AppColors.mint,
      'Where it goes',
      'It is stored on this phone in a private database that other apps cannot '
          'read. When you are signed in to a cloud account, the same records are '
          'copied to the project\'s Firebase database. When Gemini is available, '
          'the photo is also sent to Google\'s Gemini API for a second opinion '
          'and is handled under Google\'s terms.',
    ),
    (
      Icons.visibility_outlined,
      AppColors.gold,
      'Who can see it',
      'You, and the researcher running this Final Year Project. Other '
          'participants cannot see your scans or your answers.',
    ),
    (
      Icons.schedule_outlined,
      AppColors.purple,
      'How long it is kept',
      'Until the project is examined, after which the cloud copy is deleted. '
          'You can delete any saved scan from History at any time, and that '
          'deletion is pushed to the cloud copy too.',
    ),
    (
      Icons.check_circle_outline,
      AppColors.freshGreen,
      'Your choice',
      'Scanning is voluntary. You may stop whenever you like, or ask the '
          'researcher to delete everything you contributed — including records '
          'already synced — without giving a reason. Participation, refusal or '
          'withdrawal has no effect on your marks or on your standing with the '
          'university.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 18, 0),
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Close',
                    onPressed: () => Navigator.of(context).pop(
                      readOnly,
                    ),
                    icon: const Icon(Icons.close),
                    color: AppColors.muted,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      readOnly ? 'Privacy and data' : 'Before you scan',
                      style: TextStyle(
                        color: AppColors.text,
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(18, 6, 18, 18),
                children: [
                  Text(
                    readOnly
                        ? 'This is the notice you accepted when you first used '
                              'BananaID.'
                        : 'This is a student project, not a commercial app. '
                              'Please read what it stores before your first scan.',
                    style: TextStyle(
                      color: AppColors.muted,
                      fontSize: 12.5,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 16),
                  for (final (icon, color, title, body) in _sections)
                    Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.card,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 30,
                            height: 30,
                            decoration: BoxDecoration(
                              color: color.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(icon, size: 16, color: color),
                          ),
                          const SizedBox(width: 11),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  title,
                                  style: TextStyle(
                                    color: AppColors.text,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  body,
                                  style: TextStyle(
                                    color: AppColors.muted,
                                    fontSize: 12,
                                    height: 1.45,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  Text(
                    'Questions, or to delete your data: $dataNoticeContact',
                    style: TextStyle(
                      color: AppColors.muted,
                      fontSize: 11.5,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
            if (!readOnly)
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 12),
                child: Column(
                  children: [
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: () => Navigator.of(context).pop(true),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(52),
                          backgroundColor: AppColors.gold,
                          foregroundColor: AppColors.background,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: const Text(
                          'I understand and agree',
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 14.5,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(false),
                      child: Text(
                        'Not now',
                        style: TextStyle(color: AppColors.muted, fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
