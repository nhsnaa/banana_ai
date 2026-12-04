import 'package:banana_ai/src/services/inbox_service.dart';
import 'package:banana_ai/src/theme/app_colors.dart';
import 'package:banana_ai/src/widgets/inbox_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// The sheet is what a reader actually sees, so its two states and the one tappable
// row are checked here rather than inferred from the service.
void main() {
  Future<void> openSheet(
    WidgetTester tester,
    List<InboxItem> items, {
    VoidCallback? onOpenHistory,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder:
              (context) => Scaffold(
                backgroundColor: AppColors.background,
                body: Center(
                  child: ElevatedButton(
                    onPressed:
                        () => showModalBottomSheet<void>(
                          context: context,
                          backgroundColor: AppColors.card,
                          builder:
                              (_) => InboxSheet(
                                items: items,
                                onOpenHistory: onOpenHistory,
                              ),
                        ),
                    child: const Text('open inbox'),
                  ),
                ),
              ),
        ),
      ),
    );
    await tester.tap(find.text('open inbox'));
    await tester.pumpAndSettle();
  }

  testWidgets('empty inbox explains when items will appear', (tester) async {
    await openSheet(tester, const []);

    expect(find.text('Inbox'), findsOneWidget);
    expect(find.text('No notifications yet'), findsOneWidget);
    expect(find.textContaining('appear here after your first scan'), findsOneWidget);
  });

  testWidgets('lists every item and only the pending one opens history', (
    tester,
  ) async {
    var opened = 0;
    await openSheet(tester, const [
      InboxItem(
        kind: InboxKind.pendingReview,
        title: '2 saved scans still need your answer',
        body: 'Marking a result correct or incorrect turns scans into evidence.',
      ),
      InboxItem(
        kind: InboxKind.geminiUnavailable,
        title: 'Gemini was unavailable on a saved scan',
        body: 'The on-device result was saved anyway.',
      ),
      InboxItem(
        kind: InboxKind.latestScan,
        title: 'Last saved scan: Pisang Cavendish, 96%',
        body: 'Today, 09:14 AM · Camera',
      ),
    ], onOpenHistory: () => opened++);

    expect(find.text('2 saved scans still need your answer'), findsOneWidget);
    expect(find.text('Gemini was unavailable on a saved scan'), findsOneWidget);
    expect(find.text('Last saved scan: Pisang Cavendish, 96%'), findsOneWidget);

    // Exactly one row advertises the jump, and only that row jumps.
    expect(find.text('Open history'), findsOneWidget);

    await tester.tap(find.text('2 saved scans still need your answer'));
    await tester.pumpAndSettle();
    expect(opened, 1);

    // The sheet is gone after the jump.
    expect(find.text('Inbox'), findsNothing);
  });
}
