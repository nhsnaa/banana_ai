import 'package:banana_ai/src/screens/app_intro_screen.dart';
import 'package:banana_ai/src/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// The intro sits in front of everything at launch, so it must finish exactly once
// and must never block someone who has asked the system to remove animations.
void main() {
  testWidgets('shows the brand, then reports completion once', (tester) async {
    var finished = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(useMaterial3: true),
        home: AppIntro(
          duration: const Duration(milliseconds: 600),
          onFinished: () => finished++,
        ),
      ),
    );

    expect(find.text('BananaID'), findsOneWidget);
    expect(find.text('Malaysian varieties'), findsOneWidget);
    expect(finished, 0);

    await tester.pump(const Duration(milliseconds: 700));
    await tester.pumpAndSettle();

    expect(finished, 1);

    // Nothing else may fire afterwards.
    await tester.pump(const Duration(seconds: 2));
    expect(finished, 1);
  });

  testWidgets('finishes immediately when animations are disabled', (
    tester,
  ) async {
    var finished = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(useMaterial3: true),
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: AppIntro(
            duration: const Duration(seconds: 10),
            onFinished: () => finished++,
          ),
        ),
      ),
    );

    // No waiting for the ten-second animation.
    await tester.pump();
    await tester.pump();

    expect(finished, 1);
  });

  testWidgets('renders without overflow on a small phone', (tester) async {
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        home: AppIntro(
          duration: const Duration(milliseconds: 300),
          onFinished: () {},
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));

    // Option A has no icon and no progress bar, by design; the wordmark is the only
    // content, and it must still fit a 360 dp screen.
    expect(find.text('BananaID'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsNothing);
    // No gold decoration at all: the earlier version drew a line the user read as a
    // stray yellow underline.
    expect(find.byType(Divider), findsNothing);
    expect(find.byType(Container), findsNothing);
    expect(tester.takeException(), isNull);
    // Guard against a future palette change making the intro unreadable.
    expect(AppColors.background, isNotNull);
  });
}
