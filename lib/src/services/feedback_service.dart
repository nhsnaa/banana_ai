// Validates and stores overall app feedback in the local SQLite database.
import 'app_database.dart';

class FeedbackService {
  FeedbackService({AppDatabase? database})
      : _database = database ?? AppDatabase.instance;

  final AppDatabase _database;

  Future<void> submit({
    required int userId,
    required int easeOfUseRating,
    required int accuracyRating,
    required int usefulnessRating,
    required int satisfactionRating,
    required String comment,
  }) async {
    final ratings = [
      easeOfUseRating,
      accuracyRating,
      usefulnessRating,
      satisfactionRating,
    ];
    if (ratings.any((rating) => rating < 1 || rating > 5)) {
      throw ArgumentError('Each rating must be between 1 and 5.');
    }

    final database = await _database.database;
    await database.insert('feedback', {
      'user_id': userId,
      'ease_of_use_rating': easeOfUseRating,
      'accuracy_rating': accuracyRating,
      'usefulness_rating': usefulnessRating,
      'satisfaction_rating': satisfactionRating,
      'comment': comment.trim().isEmpty ? null : comment.trim(),
      'submitted_at': DateTime.now().toIso8601String(),
    });
  }
}
