// Builds the in-app inbox from data the app already holds.
//
// The bell in the scan header used to open a sheet that always said "No
// notifications yet", which reads as an unfinished feature. Nothing here is a
// fabricated announcement: every item is a fact about this participant's own
// scans, and the first one points at the action that turns scans into usable
// evidence — answering "was this correct?".
import '../models/banana_variety.dart';
import 'scan_history_store.dart';

enum InboxKind {
  /// Saved scans whose correctness question is still unanswered.
  pendingReview,

  /// Scans where the Gemini second opinion failed.
  geminiUnavailable,

  /// The most recent saved scan, as a reminder of where it lives.
  latestScan,
}

class InboxItem {
  const InboxItem({required this.kind, required this.title, required this.body});

  final InboxKind kind;
  final String title;
  final String body;

  /// Only the pending-review item has somewhere useful to go.
  bool get opensHistory => kind == InboxKind.pendingReview;
}

class InboxService {
  InboxService({ScanHistoryStore? history})
    : _history = history ?? ScanHistoryStore();

  final ScanHistoryStore _history;

  Future<List<InboxItem>> load({required int userId}) async {
    final scans = await _history.load(userId: userId);
    return buildItems(scans);
  }

  /// Kept static and pure so the rules can be tested without a database.
  static List<InboxItem> buildItems(List<ScanResult> scans) {
    // Only persisted scans can be acted on; an unsaved result disappears when the
    // screen closes.
    final saved = scans.where((scan) => scan.scanResultId != null).toList()
      ..sort(
        (a, b) => (b.scanResultId ?? 0).compareTo(a.scanResultId ?? 0),
      );
    if (saved.isEmpty) return const [];

    final items = <InboxItem>[];

    final pending = saved
        .where((scan) => scan.feedbackStatus == ScanFeedbackStatus.unanswered)
        .length;
    if (pending > 0) {
      items.add(
        InboxItem(
          kind: InboxKind.pendingReview,
          title:
              pending == 1
                  ? '1 saved scan still needs your answer'
                  : '$pending saved scans still need your answer',
          body:
              'Marking a result correct or incorrect is what turns your scans '
              'into evidence for this study.',
        ),
      );
    }

    final failedGemini = saved
        .where((scan) => scan.geminiStatus == 'failed')
        .length;
    if (failedGemini > 0) {
      items.add(
        InboxItem(
          kind: InboxKind.geminiUnavailable,
          title:
              failedGemini == 1
                  ? 'Gemini was unavailable on a saved scan'
                  : 'Gemini was unavailable on $failedGemini saved scans',
          body:
              'The on-device result was saved anyway. With a connection, scanning '
              'again also gives you the second opinion and ripeness.',
        ),
      );
    }

    final latest = saved.first;
    items.add(
      InboxItem(
        kind: InboxKind.latestScan,
        title:
            'Last saved scan: ${latest.variety.name}, ${latest.confidence}%',
        body: '${latest.dateLabel} · ${latest.source}',
      ),
    );

    return items;
  }
}
