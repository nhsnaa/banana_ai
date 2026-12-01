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
      find.text('Help improve future model versions'),
      260,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('Response recorded: Correct'), findsOneWidget);
    await tester.ensureVisible(find.text('Not correct'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Not correct'));
    await tester.pumpAndSettle();
    expect(find.text('Suggest the correct variety'), findsOneWidget);
    await tester.tap(find.text(bananaVarieties[1].name).last);
    await tester.pumpAndSettle();
    expect(savedStatus, ScanFeedbackStatus.incorrect);
    expect(savedLabel, bananaVarieties[1].name);
    expect(
      find.text('Your suggested variety: ${bananaVarieties[1].name}'),
      findsOneWidget,
    );
  });

  testWidgets('scan feedback is a single editable three-way response', (
    tester,
  ) async {
    ScanFeedbackStatus? savedStatus;
    String? savedLabel;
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
            savedLabel = correctedLabel;
          },
        ),
      ),
    );

    await tester.scrollUntilVisible(
      find.text('Help improve future model versions'),
      260,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.text('Was ${bananaVarieties[0].name} identified correctly?'),
      findsOneWidget,
    );
    expect(find.text('Yes, correct'), findsOneWidget);
    expect(find.text('Not correct'), findsOneWidget);
    expect(find.text('I am not sure'), findsOneWidget);

    await tester.ensureVisible(find.text('Not correct'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Not correct'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Non-banana').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Non-banana').last);
    await tester.pumpAndSettle();
    expect(savedStatus, ScanFeedbackStatus.incorrect);
    expect(savedLabel, 'Non-banana');
    expect(find.text('Your suggested variety: Non-banana'), findsOneWidget);

    await tester.ensureVisible(find.text('Yes, correct'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Yes, correct'));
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
      find.text('Review suggested for this match'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Review suggested for this match'), findsOneWidget);
    expect(find.textContaining('not Gemini confidence'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Other ResNet50 matches'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Other ResNet50 matches'), findsOneWidget);
    expect(find.text(bananaVarieties[3].name), findsWidgets);
    expect(find.text('37%'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Variety snapshot'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Variety snapshot'), findsOneWidget);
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
