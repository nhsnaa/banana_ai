// Widget smoke test: verifies the login screen builds and key labels appear.
import 'package:banana_ai/src/screens/login_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('BananaID login screen loads', (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: LoginScreen(onThemeChanged: (_) {})),
    );

    expect(find.text('BananaID'), findsOneWidget);
    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Sign In'), findsOneWidget);
  });
}
