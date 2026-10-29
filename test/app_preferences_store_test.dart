// Unit tests for the default preference values and local preference persistence.
import 'package:banana_ai/src/services/app_preferences_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppPreferencesStore store;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    store = AppPreferencesStore();
  });

  test('uses dark mode by default when no preference has been saved', () async {
    final preferences = await store.load();

    expect(preferences.isLightMode, isFalse);
  });

  test('persists light mode when preferences are reloaded', () async {
    final current = await store.load();
    await store.save(current.copyWith(isLightMode: true));

    final reloaded = await AppPreferencesStore().load();

    expect(reloaded.isLightMode, isTrue);
  });
}
