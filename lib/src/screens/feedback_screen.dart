// Collects the user's overall app ratings and optional written feedback.
import 'package:flutter/material.dart';

import '../models/app_user.dart';
import '../services/feedback_service.dart';
import '../theme/app_colors.dart';
import '../widgets/app_card.dart';

class FeedbackScreen extends StatefulWidget {
  const FeedbackScreen({super.key, required this.user});

  final AppUser user;

  @override
  State<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends State<FeedbackScreen> {
  final FeedbackService _feedbackService = FeedbackService();
  final TextEditingController _commentController = TextEditingController();
  int _easeOfUse = 0;
  int _resultClarity = 0;
  int _usefulness = 0;
  int _satisfaction = 0;
  bool _isSubmitting = false;
  bool _isSubmitted = false;

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  bool get _isComplete =>
      _easeOfUse > 0 &&
      _resultClarity > 0 &&
      _usefulness > 0 &&
      _satisfaction > 0;

  int get _averageRating =>
      ((_easeOfUse + _resultClarity + _usefulness + _satisfaction) / 4).round();

  Future<void> _submit() async {
    if (!_isComplete) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Please select a rating for each question.'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.cardAlt,
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      await _feedbackService.submit(
        userId: widget.user.id,
        easeOfUseRating: _easeOfUse,
        accuracyRating: _resultClarity,
        usefulnessRating: _usefulness,
        satisfactionRating: _satisfaction,
        comment: _commentController.text,
      );
      if (!mounted) return;
      setState(() => _isSubmitted = true);
    } catch (error) {
      debugPrint('Unable to save feedback: $error');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Could not save feedback. Please try again.'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.danger,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isSubmitted) {
      return _FeedbackSubmittedView(
        rating: _averageRating,
        onDone: () => Navigator.of(context).pop(),
      );
    }

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 28),
          children: [
            Row(
              children: [
                IconButton(
                  tooltip: 'Back',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.arrow_back),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Feedback & Rating',
                        style: TextStyle(
                          color: AppColors.text,
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        'Help shape future BananaID improvements',
                        style: TextStyle(color: AppColors.muted, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: AppColors.gold.withValues(alpha: 0.13),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.gold.withValues(alpha: 0.32),
                    ),
                  ),
                  child: Icon(Icons.star_outline, color: AppColors.gold),
                ),
              ],
            ),
            const SizedBox(height: 20),
            AppCard(
              color: AppColors.cardAlt,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: AppColors.freshGreen.withValues(alpha: 0.13),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      Icons.forum_outlined,
                      color: AppColors.freshGreen,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'This is feedback about the overall app experience. To review one identification, open that saved scan and choose Correct, Incorrect, or Not sure.',
                      style: TextStyle(color: AppColors.muted, height: 1.42),
                    ),
                  ),
                ],
              ),
            ),
            const SectionTitle(title: 'Your experience'),
            _RatingCard(
              icon: Icons.touch_app_outlined,
              color: AppColors.blue,
              title: 'Ease of use',
              question: 'How easy was the application to use?',
              value: _easeOfUse,
              onChanged: (value) => setState(() => _easeOfUse = value),
            ),
            _RatingCard(
              icon: Icons.visibility_outlined,
              color: AppColors.gold,
              title: 'Result clarity',
              question: 'How clear and useful were the identification results?',
              value: _resultClarity,
              onChanged: (value) => setState(() => _resultClarity = value),
            ),
            _RatingCard(
              icon: Icons.auto_awesome_outlined,
              color: AppColors.purple,
              title: 'Usefulness',
              question: 'How useful is BananaID for identifying varieties?',
              value: _usefulness,
              onChanged: (value) => setState(() => _usefulness = value),
            ),
            _RatingCard(
              icon: Icons.sentiment_satisfied_alt_outlined,
              color: AppColors.freshGreen,
              title: 'Overall satisfaction',
              question: 'How satisfied are you with BananaID?',
              value: _satisfaction,
              onChanged: (value) => setState(() => _satisfaction = value),
            ),
            const SectionTitle(title: 'Additional comment'),
            TextField(
              controller: _commentController,
              maxLength: 400,
              maxLines: 4,
              textCapitalization: TextCapitalization.sentences,
              style: TextStyle(color: AppColors.text),
              decoration: InputDecoration(
                hintText: 'What worked well, or what could be improved?',
                hintStyle: TextStyle(color: AppColors.muted),
                filled: true,
                fillColor: AppColors.card,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: AppColors.border),
                ),
              ),
            ),
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: _isSubmitting ? null : _submit,
              icon:
                  _isSubmitting
                      ? SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: AppColors.background,
                        ),
                      )
                      : const Icon(Icons.send_rounded),
              label: Text(
                _isSubmitting ? 'Saving feedback' : 'Submit feedback',
              ),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(56),
                backgroundColor: AppColors.gold,
                foregroundColor: AppColors.background,
                textStyle: const TextStyle(fontWeight: FontWeight.w900),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RatingCard extends StatelessWidget {
  const _RatingCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.question,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String question;
  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icon, color: color, size: 19),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    color: AppColors.text,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              if (value > 0)
                Text(
                  '$value / 5',
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 9),
          Text(question, style: TextStyle(color: AppColors.muted, height: 1.3)),
          const SizedBox(height: 10),
          Row(
            children: List.generate(5, (index) {
              final rating = index + 1;
              final selected = rating <= value;
              return Expanded(
                child: Semantics(
                  button: true,
                  label: '$rating out of 5',
                  child: Padding(
                    padding: EdgeInsets.only(right: index == 4 ? 0 : 7),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () => onChanged(rating),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        height: 38,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color:
                              selected
                                  ? color.withValues(alpha: 0.18)
                                  : AppColors.cardAlt,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color:
                                selected
                                    ? color.withValues(alpha: 0.78)
                                    : AppColors.border,
                          ),
                        ),
                        child: Icon(
                          selected ? Icons.star_rounded : Icons.star_border,
                          color: selected ? color : AppColors.muted,
                          size: 20,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}

class _FeedbackSubmittedView extends StatelessWidget {
  const _FeedbackSubmittedView({required this.rating, required this.onDone});

  final int rating;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(28, 24, 28, 32),
            child: Column(
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: IconButton(
                    tooltip: 'Close',
                    onPressed: onDone,
                    icon: const Icon(Icons.arrow_back),
                  ),
                ),
                const SizedBox(height: 28),
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0.55, end: 1),
                  duration: const Duration(milliseconds: 680),
                  curve: Curves.easeOutBack,
                  builder:
                      (context, value, child) => Transform.scale(
                        scale: value,
                        // The back curve intentionally overshoots 1.0; opacity
                        // must always remain within Flutter's valid 0..1 range.
                        child: Opacity(
                          opacity: value > 1 ? 1 : value,
                          child: child,
                        ),
                      ),
                  child: Container(
                    width: 112,
                    height: 112,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.freshGreen.withValues(alpha: 0.12),
                      border: Border.all(
                        color: AppColors.freshGreen.withValues(alpha: 0.75),
                        width: 1.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.freshGreen.withValues(alpha: 0.19),
                          blurRadius: 32,
                          spreadRadius: 7,
                        ),
                      ],
                    ),
                    child: Center(
                      child: Container(
                        width: 76,
                        height: 76,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.freshGreen,
                        ),
                        child: Icon(
                          Icons.check_rounded,
                          color: AppColors.background,
                          size: 43,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 30),
                Text(
                  'Feedback submitted!',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.text,
                    fontSize: 25,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Your overall experience rating has been saved with your BananaID account on this device.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.muted, height: 1.45),
                ),
                const SizedBox(height: 22),
                AppCard(
                  color: AppColors.cardAlt,
                  child: Row(
                    children: [
                      Icon(Icons.star_rounded, color: AppColors.gold, size: 29),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          '$rating / 5 overall rating recorded',
                          style: TextStyle(
                            color: AppColors.text,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                AppCard(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.info_outline, color: AppColors.blue),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Experience feedback helps prioritise app improvements. Scan-specific responses are recorded separately and can be reviewed when preparing a future model update.',
                          style: TextStyle(
                            color: AppColors.muted,
                            height: 1.42,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 26),
                FilledButton(
                  onPressed: onDone,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(56),
                    backgroundColor: AppColors.gold,
                    foregroundColor: AppColors.background,
                    textStyle: const TextStyle(fontWeight: FontWeight.w900),
                  ),
                  child: const Text('Done'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
