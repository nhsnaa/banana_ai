import 'package:banana_ai/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('BananaID login screen loads', (tester) async {
    await tester.pumpWidget(const BananaIdApp());

    expect(find.text('BananaID'), findsOneWidget);
    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Sign In'), findsOneWidget);
  });
}
