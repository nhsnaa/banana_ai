import 'package:banana_ai/src/data/banana_data.dart';
import 'package:banana_ai/src/models/banana_variety.dart';
import 'package:banana_ai/src/services/inbox_service.dart';
import 'package:flutter_test/flutter_test.dart';

// Every inbox line is a claim about the participant's own data, so the rules are
// checked directly: what counts as pending, what is ignored, and which scan is
// "last".
void main() {
  ScanResult scan({
    int? id,
    int confidence = 90,
    ScanFeedbackStatus status = ScanFeedbackStatus.unanswered,
    String geminiStatus = 'received',
    String dateLabel = 'Today, 09:14 AM',
  }) {
    return ScanResult(
      variety: bananaVarieties[0],
      confidence: confidence,
      dateLabel: dateLabel,
      source: 'Camera',
      scanResultId: id,
      feedbackStatus: status,
      geminiStatus: geminiStatus,
    );
  }

  test('says nothing when there is nothing saved', () {
    expect(InboxService.buildItems(const []), isEmpty);
    // An unsaved result disappears with the screen, so it cannot be acted on.
    expect(InboxService.buildItems([scan()]), isEmpty);
  });

  test('a saved unanswered scan produces a pending item', () {
    final items = InboxService.buildItems([scan(id: 1)]);

    expect(items.map((item) => item.kind), [
      InboxKind.pendingReview,
      InboxKind.latestScan,
    ]);
    expect(items.first.title, '1 saved scan still needs your answer');
    expect(items.first.opensHistory, isTrue);
  });

  test('counts only answered-missing scans, with plural wording', () {
    final items = InboxService.buildItems([
      scan(id: 1),
      scan(id: 2),
      scan(id: 3, status: ScanFeedbackStatus.correct),
    ]);

    expect(
      items.first.title,
      '2 saved scans still need your answer',
    );
  });

  test('an answered scan produces no pending item', () {
    final items = InboxService.buildItems([
      scan(id: 1, status: ScanFeedbackStatus.incorrect),
    ]);

    expect(items.single.kind, InboxKind.latestScan);
  });

  test('reports Gemini failures without blaming the saved result', () {
    final items = InboxService.buildItems([
      scan(id: 1, status: ScanFeedbackStatus.correct, geminiStatus: 'failed'),
    ]);

    expect(items.map((item) => item.kind), [
      InboxKind.geminiUnavailable,
      InboxKind.latestScan,
    ]);
    expect(items.first.title, contains('Gemini was unavailable'));
    expect(items.first.opensHistory, isFalse);
  });

  test('"last scan" means highest id, not first in the list', () {
    final items = InboxService.buildItems([
      scan(id: 4, confidence: 71),
      scan(id: 9, confidence: 93),
      scan(id: 2, confidence: 88),
    ]);

    final latest = items.last;
    expect(latest.kind, InboxKind.latestScan);
    expect(latest.title, contains('93%'));
  });
}
