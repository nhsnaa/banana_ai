import 'package:banana_ai/src/screens/data_notice_screen.dart';
import 'package:banana_ai/src/services/app_preferences_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Consent is either recorded or it is not: the scan screen depends on the answer,
// so each path is checked rather than assumed.
void main() {
  Future<void> openNotice(WidgetTester tester, {bool readOnly = false}) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder:
              (context) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed:
                        () => showDataNotice(context, readOnly: readOnly),
                    child: const Text('open notice'),
                  ),
                ),
              ),
        ),
      ),
    );
    await tester.tap(find.text('open notice'));
    await tester.pumpAndSettle();
  }

  testWidgets('agreeing closes the notice and reports acceptance', (
    tester,
  ) async {
    bool? accepted;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder:
              (context) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed:
                        () async => accepted = await showDataNotice(context),
                    child: const Text('open notice'),
                  ),
                ),
              ),
        ),
      ),
    );

    await tester.tap(find.text('open notice'));
    await tester.pumpAndSettle();

    expect(find.text('Before you scan'), findsOneWidget);
    expect(find.text('What BananaID collects'), findsOneWidget);

    // The withdrawal promise sits at the end of a lazily built list, so scroll
    // to it: a promise nobody can scroll to is not a promise.
    await tester.scrollUntilVisible(
      find.textContaining('no effect on your marks'),
      220,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('no effect on your marks'), findsOneWidget);

    await tester.tap(find.text('I understand and agree'));
    await tester.pumpAndSettle();
    expect(accepted, isTrue);
  });

  testWidgets('declining closes the notice and reports refusal', (
    tester,
  ) async {
    bool? accepted;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder:
              (context) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed:
                        () async => accepted = await showDataNotice(context),
                    child: const Text('open notice'),
                  ),
                ),
              ),
        ),
      ),
    );

    await tester.tap(find.text('open notice'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();
    expect(accepted, isFalse);
  });

  testWidgets('the settings view has no consent buttons', (tester) async {
    await openNotice(tester, readOnly: true);

    expect(find.text('Privacy and data'), findsOneWidget);
    expect(find.text('I understand and agree'), findsNothing);
    expect(find.text('Not now'), findsNothing);
    expect(find.textContaining('notice you accepted'), findsOneWidget);
  });

  test('acceptance is remembered and can be cleared', () async {
    SharedPreferences.setMockInitialValues({});
    final store = AppPreferencesStore();

    expect(await store.hasAcceptedDataNotice(), isFalse);

    await store.acceptDataNotice();
    expect(await store.hasAcceptedDataNotice(), isTrue);

    await store.clearDataNotice();
    expect(await store.hasAcceptedDataNotice(), isFalse);
  });
}
