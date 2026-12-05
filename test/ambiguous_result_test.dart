import 'package:banana_ai/src/data/banana_data.dart';
import 'package:banana_ai/src/models/banana_variety.dart';
import 'package:banana_ai/src/screens/result_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// A high score with a tiny lead is still an ambiguous photo. The app used to warn
// only below 70%, which let "88% vs 85%" through as if it were a decision.
void main() {
  ScanResult build({required int confidence, required int runnerUp}) {
    final top = bananaVarieties.firstWhere((v) => v.name == 'Pisang Mas');
    return ScanResult(
      variety: top,
      confidence: confidence,
      dateLabel: 'Today, 09:14 AM',
      source: 'Camera',
      scanResultId: 3,
      alternatives: [
        PredictionAlternative(name: 'Pisang Cavendish', score: runnerUp),
      ],
    );
  }

  group('narrow lead detection', () {
    test('a two-point gap counts as ambiguous', () {
      expect(build(confidence: 88, runnerUp: 86).hasNarrowLead, isTrue);
    });

    test('a wide gap does not', () {
      expect(build(confidence: 88, runnerUp: 40).hasNarrowLead, isFalse);
    });

    test('no alternatives means no lead to compare', () {
      final result = ScanResult(
        variety: bananaVarieties.first,
        confidence: 96,
        dateLabel: 'Today',
        source: 'Camera',
      );
      expect(result.runnerUp, isNull);
      expect(result.hasNarrowLead, isFalse);
    });

    test('a low score is uncertain even with a wide gap', () {
      // The Pisang Shaba scan: Tanduk 51%, Shaba 38%, a 13-point gap. Not a close
      // call, but far too weak to report as an answer.
      expect(build(confidence: 51, runnerUp: 38).isUncertain, isTrue);
      expect(build(confidence: 96, runnerUp: 40).isUncertain, isFalse);
    });

    test('the threshold boundary is inclusive', () {
      const limit = ScanResult.narrowLeadThreshold;
      expect(build(confidence: 90, runnerUp: 90 - limit).hasNarrowLead, isTrue);
      expect(
        build(confidence: 90, runnerUp: 90 - limit - 1).hasNarrowLead,
        isFalse,
      );
    });
  });

  testWidgets('a weak 51% answer still shows the comparison, with its own wording', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(home: ResultScreen(result: build(confidence: 51, runnerUp: 38))),
    );
    await tester.pump();

    final scrollable = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(
      find.text('Check the fruit, not the app'),
      200,
      scrollable: scrollable,
    );
    await tester.pump();

    // Weak, not close: the wording must not claim the two are neck and neck.
    expect(find.textContaining('best match is only 51%'), findsOneWidget);
    expect(find.textContaining('differ by only'), findsNothing);
    expect(find.text('FIRST CHOICE'), findsOneWidget);
    expect(find.text('CLOSE SECOND'), findsOneWidget);
  });

  testWidgets('a narrow lead shows both candidates and their features', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(home: ResultScreen(result: build(confidence: 88, runnerUp: 85))),
    );
    await tester.pump();

    final scrollable = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(
      find.text('Check the fruit, not the app'),
      200,
      scrollable: scrollable,
    );
    await tester.pump();

    // The card names the gap so the reader knows why it appeared at 88%.
    expect(find.textContaining('differ by only 3 points'), findsOneWidget);

    // Both sides of the comparison carry the guide's own physical description,
    // which is the whole point: the user checks the fruit, not the app.
    final mas = bananaVarieties.firstWhere((v) => v.name == 'Pisang Mas');
    final cavendish = bananaVarieties.firstWhere(
      (v) => v.name == 'Pisang Cavendish',
    );
    await tester.scrollUntilVisible(
      find.text(cavendish.visualFeatures),
      160,
      scrollable: scrollable,
    );
    await tester.pump();
    expect(find.text(cavendish.visualFeatures), findsOneWidget);
    expect(find.textContaining(mas.visualFeatures), findsWidgets);
    expect(find.textContaining('cannot judge taste'), findsOneWidget);

    // Both candidates now carry their reference photo, so the reader can compare the
    // fruit against a known-good example rather than trusting a percentage.
    expect(find.text('FIRST CHOICE'), findsOneWidget);
    expect(find.text('CLOSE SECOND'), findsOneWidget);
    final images = tester.widgetList<Image>(find.byType(Image)).toList();
    expect(images.length, greaterThanOrEqualTo(2));
  });
}
