import 'package:carebridge/domain/settings_code.dart';
import 'package:carebridge/infrastructure/shared_preferences_settings_code_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A device whose storage is full.
class _RefusingPreferences extends Fake implements SharedPreferences {
  @override
  Future<bool> setString(String key, String value) async => false;
  @override
  Future<bool> remove(String key) async => false;
}

void main() {
  const key = SharedPreferencesSettingsCodeStore.key;

  test('has no code before the first save', () async {
    SharedPreferences.setMockInitialValues({});
    expect(await SharedPreferencesSettingsCodeStore().load(), isNull);
  });

  test('reads back the code that was saved last', () async {
    SharedPreferences.setMockInitialValues({});
    final store = SharedPreferencesSettingsCodeStore();
    await store.save(SettingsCode.of('1234'));
    await store.save(SettingsCode.of('5678'));
    final code = (await SharedPreferencesSettingsCodeStore().load())!;
    expect(code.matches('5678'), isTrue);
    expect(code.matches('1234'), isFalse);
  });

  test('never saves the digits', () async {
    SharedPreferences.setMockInitialValues({});
    await SharedPreferencesSettingsCodeStore().save(SettingsCode.of('8361'));
    final saved = (await SharedPreferences.getInstance()).getString(key)!;
    // The hash is hexadecimal, so its digits may be there by chance.
    expect(
      saved,
      matches(
        RegExp(r'^\{"salt":"[A-Za-z0-9+/]{22}==","hash":"[0-9a-f]{64}"\}$'),
      ),
    );
  });

  test('erasing removes the code', () async {
    SharedPreferences.setMockInitialValues({});
    final store = SharedPreferencesSettingsCodeStore();
    await store.save(SettingsCode.of('1234'));
    await store.erase();
    expect(await store.load(), isNull);
    expect((await SharedPreferences.getInstance()).getKeys(), isEmpty);
  });

  test('says when what is saved is not a code', () async {
    for (final damaged in <Object>[
      1234,
      'not json',
      '{"salt":"a"}',
      '{"salt":"a","hash":1}',
      '{"salt":"a","hash":"b","digits":"1234"}',
    ]) {
      SharedPreferences.setMockInitialValues({key: damaged});
      await expectLater(
        SharedPreferencesSettingsCodeStore().load(),
        throwsFormatException,
        reason: '$damaged',
      );
    }
  });

  test('says when the device did not save or remove it', () async {
    final store = SharedPreferencesSettingsCodeStore(
      preferences: () async => _RefusingPreferences(),
    );
    await expectLater(store.save(SettingsCode.of('1234')), throwsStateError);
    await expectLater(store.erase(), throwsStateError);
  });
}
