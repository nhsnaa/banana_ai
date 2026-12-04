import 'dart:typed_data';

import 'package:banana_ai/src/data/banana_data.dart';
import 'package:banana_ai/src/models/banana_variety.dart';
import 'package:banana_ai/src/screens/result_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// The result screen is the app's screen: it must keep the photo, the Gemini
// second opinion (with ripeness) and the model score, and it must not overflow
// at a 360 dp phone width. An overflow fails the test.
void main() {
  // Smallest valid PNG (1x1) so Image.memory decodes without a real photo.
  final onePixelPng = Uint8List.fromList(<int>[
    0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, //
    0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52,
    0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
    0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4,
    0x89, 0x00, 0x00, 0x00, 0x0A, 0x49, 0x44, 0x41,
    0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
    0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00,
    0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE,
    0x42, 0x60, 0x82,
  ]);

  ScanResult buildResult({int confidence = 96, int? geminiScore}) {
    return ScanResult(
      variety: bananaVarieties[0],
      confidence: confidence,
      dateLabel: 'Today, 09:14 AM',
      source: 'Camera',
      modelPredictionLabel: bananaVarieties[0].name,
      modelPredictionConfidence: geminiScore ?? confidence,
      geminiInsight: GeminiScanInsight(
        suggestedVariety: bananaVarieties[0].name,
        reason:
            'The ridged, angular fruit and yellow-green skin are consistent with this variety.',
        ripeness: 'Ripe',
        storageTip: 'Keep at room temperature and eat within three days.',
      ),
    );
  }

  testWidgets('keeps photo, score ring, Gemini insight and ripeness', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        home: ResultScreen(
          result: buildResult(),
          imageBytes: onePixelPng,
          source: 'Camera',
        ),
      ),
    );
    await tester.pump();

    final scrollable = find.byType(Scrollable).first;

    // Photo is present, with the score ring on top of it.
    expect(find.byType(Image), findsWidgets);
    expect(find.text('96%'), findsOneWidget);
    expect(find.text('match'), findsOneWidget);

    // Score explanation card sits under the photo.
    await tester.scrollUntilVisible(
      find.textContaining('not Gemini confidence'),
      220,
      scrollable: scrollable,
    );
    await tester.pump();
    expect(find.textContaining('not Gemini confidence'), findsOneWidget);

    // Gemini second opinion survives, further down the page.
    await tester.scrollUntilVisible(
      find.text('Gemini additional insight'),
      220,
      scrollable: scrollable,
    );
    await tester.pump();
    expect(find.text('Gemini additional insight'), findsOneWidget);

    // Ripeness block: header label, the stage label, and the four-step track.
    await tester.scrollUntilVisible(
      find.text('Ripeness from photo'),
      220,
      scrollable: scrollable,
    );
    await tester.pump();
    expect(find.text('Ripeness from photo'), findsOneWidget);
    expect(find.text('Ripe'), findsNWidgets(2));
    expect(find.textContaining('Visual estimate only'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Variety snapshot'),
      220,
      scrollable: scrollable,
    );
    await tester.pump();
    expect(find.text('Variety snapshot'), findsOneWidget);
  });

  testWidgets('low score still offers review and alternatives', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        home: ResultScreen(
          result: buildResult(confidence: 54),
          imageBytes: onePixelPng,
          source: 'Camera',
          onScanAgain: () {},
        ),
      ),
    );
    await tester.pump();

    expect(find.text('54%'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Review suggested for this match'),
      220,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump();
    expect(find.text('Review suggested for this match'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Gemini additional insight'),
      220,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump();
    expect(find.text('Gemini additional insight'), findsOneWidget);
  });
}
