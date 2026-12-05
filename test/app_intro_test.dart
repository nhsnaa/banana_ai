import 'package:banana_ai/src/screens/app_intro_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// The intro sits in front of everything at launch. Two failures are guarded here:
// it must finish exactly once, and its text must never inherit Flutter's fallback
// text theme (yellow double underline for text outside a Material).
void main() {
  Future<void> pumpIntro(WidgetTester tester, {VoidCallback? onFinished}) {
    return tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(useMaterial3: true),
        home: AppIntro(
          duration: const Duration(milliseconds: 600),
          onFinished: onFinished ?? () {},
        ),
      ),
    );
  }

  testWidgets('shows the brand, then reports completion once', (tester) async {
    var finished = 0;
    await pumpIntro(tester, onFinished: () => finished++);

    expect(find.text('BananaID'), findsOneWidget);
    expect(find.text('MALAYSIAN VARIETIES'), findsOneWidget);
    expect(find.text('Identified on this device'), findsOneWidget);
    expect(finished, 0);

    await tester.pump(const Duration(milliseconds: 700));
    await tester.pumpAndSettle();
    expect(finished, 1);

    // Nothing else may fire afterwards.
    await tester.pump(const Duration(seconds: 2));
    expect(finished, 1);
  });

  testWidgets('text is not underlined by the fallback theme', (tester) async {
    await pumpIntro(tester);
    await tester.pump(const Duration(milliseconds: 700));

    // Flutter underlines text in yellow when no Material is above it. The intro is
    // mounted in a Stack at the root, so it supplies its own Material for this.
    final style = DefaultTextStyle.of(tester.element(find.text('BananaID')));
    expect(style.style.decoration, isNot(TextDecoration.underline));
    expect(find.byType(Material), findsWidgets);
  });

  testWidgets('confirms the mechanism: text without Material is underlined', (
    tester,
  ) async {
    // This is the failure the wrapper prevents. If Flutter ever stops applying the
    // fallback theme, this test fails and the comment in app_intro_screen.dart is
    // out of date — better than a stale explanation nobody checks.
    await tester.pumpWidget(
      const MaterialApp(home: Center(child: Text('bare text'))),
    );

    final fallback = DefaultTextStyle.of(tester.element(find.text('bare text')));
    expect(fallback.style.decoration, TextDecoration.underline);
    expect(fallback.style.decorationStyle, TextDecorationStyle.double);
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

    await tester.pump();
    await tester.pump();
    expect(finished, 1);
  });

  testWidgets('renders without overflow on a small phone', (tester) async {
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await pumpIntro(tester);
    await tester.pump(const Duration(milliseconds: 700));

    expect(find.text('BananaID'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(find.byType(Divider), findsNothing);
    // Editorial uses the canopy photograph; the decode is accepted here because the
    // photo is the whole point of this direction, unlike the plain-gradient variant.
    expect(find.byType(Image), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
