import 'package:carebridge/domain/preferences/preferences.dart';
import 'package:carebridge/infrastructure/shared_preferences_preferences_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const key = SharedPreferencesPreferencesStore.key;
  const highContrastKey = SharedPreferencesPreferencesStore.highContrastKey;
  const highContrast = Preferences(
    display: DisplayPreferences(highContrast: true),
  );

  Future<Preferences?> loadFrom(Map<String, Object> values) {
    SharedPreferences.setMockInitialValues(values);
    return SharedPreferencesPreferencesStore().load();
  }

  test('has nothing before the first save', () async {
    expect(await loadFrom({}), isNull);
  });

  test('reads back what was saved', () async {
    SharedPreferences.setMockInitialValues({});
    final preferences = highContrast.copyWith(
      touch: const TouchPreferences(hold: HoldTime.short),
    );
    await SharedPreferencesPreferencesStore().save(preferences);
    expect(await SharedPreferencesPreferencesStore().load(), preferences);
  });

  test('keeps high contrast from an earlier version, both ways', () async {
    expect(await loadFrom({highContrastKey: true}), highContrast);
    SharedPreferences.setMockInitialValues({});
    await SharedPreferencesPreferencesStore().save(highContrast);
    final stored = await SharedPreferences.getInstance();
    expect(stored.getBool(highContrastKey), isTrue);
  });

  test('damaged settings still keep high contrast when it is known', () async {
    expect(
      await loadFrom({key: '{"display":', highContrastKey: true}),
      highContrast,
    );
    expect(await loadFrom({key: 5}), isNull);
    expect(await loadFrom({highContrastKey: 'yes'}), isNull);
  });

  test('erasing forgets everything', () async {
    SharedPreferences.setMockInitialValues({});
    final store = SharedPreferencesPreferencesStore();
    await store.save(highContrast);
    await store.erase();
    expect(await store.load(), isNull);
    expect((await SharedPreferences.getInstance()).getKeys(), isEmpty);
  });
}
