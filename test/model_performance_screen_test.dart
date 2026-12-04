import 'package:banana_ai/src/models/app_user.dart';
import 'package:banana_ai/src/screens/model_performance_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// Guards the model performance screen: the summary must be visible without
// scrolling, the detail sections must expand, and nothing may overflow at a
// small phone width (360 dp) — an overflow fails the test.
void main() {
  testWidgets('summary shows and detail sections expand without overflow', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(useMaterial3: true),
        home: ModelPerformanceScreen(
          user: AppUser(
            id: 1,
            name: 'Aina',
            email: 'aina@example.com',
            createdAt: DateTime(2026),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('AI Performance'), findsOneWidget);
    expect(find.text('91.48'), findsOneWidget);
    expect(find.textContaining('9 of every 10'), findsOneWidget);

    await tester.tap(find.text('Technical detail'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Where the errors are'), findsOneWidget);

    await tester.dragUntilVisible(
      find.text('Where the errors are'),
      find.byType(ListView),
      const Offset(0, -160),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Precision, recall and F1'), findsOneWidget);

    // The trade-off card now carries the measured accuracy of both models.
    await tester.scrollUntilVisible(
      find.text('Measured trade-off'),
      160,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump();
    expect(find.text('Measured trade-off'), findsOneWidget);
    expect(find.text('85.80%'), findsOneWidget);
    expect(find.text('91.48%'), findsOneWidget);
  });
}
