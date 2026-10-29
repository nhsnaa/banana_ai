import 'package:banana_ai/src/data/banana_data.dart';
import 'package:banana_ai/src/models/banana_variety.dart';
import 'package:banana_ai/src/screens/result_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('saved scan shows its real confirmation and history actions', (
    tester,
  ) async {
    var deleteRequested = false;
    final result = ScanResult(
      variety: bananaVarieties[0],
      confidence: 96,
      dateLabel: 'Today, 09:14 AM',
      source: 'Camera',
      scanResultId: 7,
      feedbackStatus: ScanFeedbackStatus.correct,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: ResultScreen(
          source: result.source,
          result: result,
          isHistoryView: true,
          onDeleteScan: () async {
            deleteRequested = true;
          },
        ),
      ),
    );

    expect(find.text('Saved Scan'), findsOneWidget);
    expect(find.text('Today, 09:14 AM'), findsOneWidget);
    expect(find.byTooltip('Share result'), findsOneWidget);
    expect(find.byTooltip('Delete saved scan'), findsOneWidget);
    await tester.tap(find.byTooltip('Delete saved scan'));
    await tester.pumpAndSettle();
    expect(find.text('Delete saved scan?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(deleteRequested, isTrue);
  });

  testWidgets('saved scan stores a corrected label with incorrect feedback', (
    tester,
  ) async {
    ScanFeedbackStatus? savedStatus;
    String? savedLabel;
    final result = ScanResult(
      variety: bananaVarieties[0],
      confidence: 96,
      dateLabel: 'Today, 09:14 AM',
      source: 'Camera',
      scanResultId: 7,
      feedbackStatus: ScanFeedbackStatus.correct,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: ResultScreen(
          result: result,
          isHistoryView: true,
          onFeedbackChanged: (status, correctedLabel) async {
            savedStatus = status;
            savedLabel = correctedLabel;
          },
        ),
      ),
    );

    await tester.scrollUntilVisible(
      find.text('Was this identification correct?'),
      260,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('Saved response: Correct'), findsOneWidget);
    await tester.ensureVisible(find.text('Incorrect'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Incorrect'));
    await tester.pumpAndSettle();
    expect(find.text('What should the result be?'), findsOneWidget);
    await tester.tap(find.text('Pisang Mas').last);
    await tester.pumpAndSettle();
    expect(savedStatus, ScanFeedbackStatus.incorrect);
    expect(savedLabel, 'Pisang Mas');
    expect(find.textContaining('Saved response: Incorrect'), findsOneWidget);
    expect(find.text('Suggested label: Pisang Mas'), findsOneWidget);
  });

  testWidgets('scan feedback is a single editable three-way response', (
    tester,
  ) async {
    ScanFeedbackStatus? savedStatus;
    final result = ScanResult(
      variety: bananaVarieties[0],
      confidence: 62,
      dateLabel: 'Today, 10:00 AM',
      source: 'Gallery',
      scanResultId: 9,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: ResultScreen(
          result: result,
          onFeedbackChanged: (status, correctedLabel) async {
            savedStatus = status;
          },
        ),
      ),
    );

    await tester.scrollUntilVisible(
      find.text('Was this identification correct?'),
      260,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Correct'), findsOneWidget);
    expect(find.text('Incorrect'), findsOneWidget);
    expect(find.text('Not sure'), findsOneWidget);

    await tester.ensureVisible(find.text('Incorrect'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Incorrect'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Non-banana').last);
    await tester.pumpAndSettle();
    expect(savedStatus, ScanFeedbackStatus.incorrect);
    expect(find.textContaining('Saved response: Incorrect'), findsOneWidget);

    await tester.tap(find.text('Correct'));
    await tester.pumpAndSettle();
    expect(savedStatus, ScanFeedbackStatus.correct);
  });

  testWidgets('low model score explains uncertainty and shows alternatives', (
    tester,
  ) async {
    final result = ScanResult(
      variety: bananaVarieties[0],
      confidence: 48,
      dateLabel: 'Just now',
      source: 'Gallery',
      scanResultId: 15,
      alternatives: [
        PredictionAlternative(name: bananaVarieties[3].name, score: 37),
        PredictionAlternative(name: bananaVarieties[2].name, score: 13),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: ResultScreen(imageBytes: null, source: 'Gallery', result: result),
      ),
    );

    expect(find.text('Gallery photo'), findsOneWidget);
    expect(find.text('Saved to History'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Review recommended'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Review recommended'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Pisang Raja Udang'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Other possible matches'), findsOneWidget);
    expect(find.text('Pisang Raja Udang'), findsOneWidget);
    expect(find.text('37%'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.textContaining('not a measure of overall accuracy'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.textContaining('not a measure of overall accuracy'),
      findsOneWidget,
    );
    await tester.scrollUntilVisible(
      find.text('Variety Guide'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Variety Guide'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('15-22 cm'),
      280,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Typical length'), findsOneWidget);
    expect(find.text('15-22 cm'), findsOneWidget);
  });

  testWidgets('saved scan summarizes facts and ranks non-banana when needed', (
    tester,
  ) async {
    final result = ScanResult(
      variety: bananaVarieties[2],
      confidence: 88,
      dateLabel: 'Yesterday, 10:30 AM',
      source: 'Gallery',
      alternatives: [
        PredictionAlternative(name: 'Non-banana', score: 7),
        PredictionAlternative(name: 'Pisang Shaba', score: 5),
      ],
      hasCompleteTopThree: true,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: ResultScreen(
          source: result.source,
          result: result,
          isHistoryView: true,
        ),
      ),
    );

    await tester.scrollUntilVisible(
      find.text('Identification Summary'),
      280,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Scientific name'), findsOneWidget);
    expect(find.text('Scan method'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Top 3 model outputs'),
      280,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.scrollUntilVisible(
      find.text('Non-banana'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Top 3 model outputs'), findsOneWidget);
    expect(find.text('Pisang Mas'), findsOneWidget);
    expect(find.text('Non-banana'), findsOneWidget);
  });
}
// Tests that uncertain predictions are described cautiously and the result
// screen's key confidence/review states render correctly.
