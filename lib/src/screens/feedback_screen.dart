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
  int _accuracy = 0;
  int _usefulness = 0;
  int _satisfaction = 0;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  bool get _isComplete =>
      _easeOfUse > 0 && _accuracy > 0 && _usefulness > 0 && _satisfaction > 0;

  Future<void> _submit() async {
    if (!_isComplete) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Please select a rating for each question.'),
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
        accuracyRating: _accuracy,
        usefulnessRating: _usefulness,
        satisfactionRating: _satisfaction,
        comment: _commentController.text,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Thank you. Your feedback has been saved.'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.cardAlt,
        ),
      );
      Navigator.of(context).pop();
    } catch (error) {
      debugPrint('Unable to save feedback: $error');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not save feedback. Please try again.'),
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
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
          children: [
            Row(
              children: [
                IconButton(
                  tooltip: 'Back',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: Icon(Icons.arrow_back),
                ),
                SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'App Feedback',
                    style: TextStyle(
                      color: AppColors.text,
                      fontSize: 23,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 8),
            Text(
              'Rate your overall experience with BananaID. To respond to one identification, open that scan and choose Correct, Incorrect, or Not sure.',
              style: TextStyle(color: AppColors.muted, height: 1.4),
            ),
            SizedBox(height: 18),
            _RatingCard(
              title: 'Ease of use',
              question: 'How easy was the application to use?',
              value: _easeOfUse,
              onChanged: (value) => setState(() => _easeOfUse = value),
            ),
            _RatingCard(
              title: 'Result clarity',
              question: 'How clear and useful were the identification results?',
              value: _accuracy,
              onChanged: (value) => setState(() => _accuracy = value),
            ),
            _RatingCard(
              title: 'Usefulness',
              question: 'How useful is BananaID for identifying varieties?',
              value: _usefulness,
              onChanged: (value) => setState(() => _usefulness = value),
            ),
            _RatingCard(
              title: 'Overall satisfaction',
              question: 'How satisfied are you with the application?',
              value: _satisfaction,
              onChanged: (value) => setState(() => _satisfaction = value),
            ),
            SectionTitle(title: 'Optional Comment'),
            TextField(
              controller: _commentController,
              maxLength: 400,
              maxLines: 4,
              textCapitalization: TextCapitalization.sentences,
              style: TextStyle(color: AppColors.text),
              decoration: InputDecoration(
                hintText: 'Tell us what worked well or could be improved.',
                hintStyle: TextStyle(color: AppColors.muted),
                filled: true,
                fillColor: AppColors.card,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: AppColors.border),
                ),
              ),
            ),
            SizedBox(height: 12),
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
                      : Icon(Icons.send_outlined),
              label: Text(
                _isSubmitting ? 'Saving Feedback' : 'Submit Feedback',
              ),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(54),
                backgroundColor: AppColors.gold,
                foregroundColor: AppColors.background,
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
    required this.title,
    required this.question,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String question;
  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      margin: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: AppColors.text,
              fontWeight: FontWeight.w900,
            ),
          ),
          SizedBox(height: 4),
          Text(
            question,
            style: TextStyle(color: AppColors.muted, height: 1.35),
          ),
          SizedBox(height: 10),
          Row(
            children: List.generate(5, (index) {
              final rating = index + 1;
              return IconButton(
                tooltip: '$rating out of 5',
                onPressed: () => onChanged(rating),
                icon: Icon(
                  rating <= value ? Icons.star : Icons.star_border,
                  color: AppColors.gold,
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}
