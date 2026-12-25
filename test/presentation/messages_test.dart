// Menus and messages in English and Vietnamese.
import 'dart:convert';
import 'dart:io';

import 'package:carebridge/domain/board/board_language.dart';
import 'package:carebridge/domain/preferences/preferences.dart';
import 'package:carebridge/l10n/app_localizations.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/board_harness.dart';
import '../support/fake_preferences_store.dart';
import '../support/sdk_fonts.dart';

Map<String, String> _messagesIn(BoardLanguage language) {
  final file = File('lib/l10n/app_${language.code}.arb');
  final json = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
  return {
    for (final MapEntry(:key, :value) in json.entries)
      if (!key.startsWith('@')) key: value as String,
  };
}

/// The names a message fills in, such as `{phrase}`, and not the words of a
/// plural form, such as `=0{None}`.
Set<String> _placeholders(String message) => {
  for (final match in RegExp(r'(?<!\w)\{(\w+)[},]').allMatches(message))
    match[1]!,
};

void main() {
  setUpAll(loadSdkFonts);

  final english = _messagesIn(BoardLanguage.english);
  final vietnamese = _messagesIn(BoardLanguage.vietnamese);

  test('every message is in both languages and fills in the same things', () {
    expect(vietnamese.keys, english.keys);
    for (final MapEntry(:key, value: message) in english.entries) {
      final translated = vietnamese[key]!;
      expect(translated.trim(), isNotEmpty, reason: key);
      expect(_placeholders(translated), _placeholders(message), reason: key);
    }
  });

  test('every board language has its own menus', () {
    expect(AppLocalizations.supportedLocales, [
      for (final language in BoardLanguage.values) Locale(language.code),
    ]);
  });

  for (final (locale, title, back) in const [
    (Locale('vi', 'VN'), 'Cài đặt', 'Trở lại bảng'),
    (Locale('en', 'GB'), 'Settings', 'Back to board'),
    // Any other language falls back to English.
    (Locale('fr', 'FR'), 'Settings', 'Back to board'),
  ]) {
    testWidgets('on a device in $locale settings say "$title", and the board '
        'keeps its own language', (tester) async {
      tester.platformDispatcher.localesTestValue = [locale];
      addTearDown(tester.platformDispatcher.clearLocalesTestValue);
      await pumpCareBridge(tester);
      expect(find.text('Choose what you want to say'), findsOneWidget);
      await holdSettingsButton(tester);
      expect(find.text(title), findsOneWidget);
      expect(find.text(back), findsOneWidget);
    });
  }

  testWidgets('the language chosen for settings is used whatever the device '
      'is set to', (tester) async {
    await pumpCareBridge(
      tester,
      store: FakePreferencesStore(
        const Preferences(menuLanguage: MenuLanguage.vietnamese),
      ),
    );
    await holdSettingsButton(tester);
    expect(find.text('Cài đặt'), findsOneWidget);
  });
}
