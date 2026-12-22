// Hearing what a choice will say before it is saved (GitHub issue #12), and
// the words CareBridge can suggest in the other language.
import 'dart:async';

import 'package:carebridge/domain/board/board_choice.dart';
import 'package:carebridge/domain/board/board_language.dart';
import 'package:carebridge/domain/board/vietnamese_self.dart';
import 'package:carebridge/domain/preferences/preferences.dart';
import 'package:carebridge/services/speech_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/board_harness.dart';
import '../../support/sdk_fonts.dart';
import 'form_harness.dart';

void main() {
  setUpAll(loadSdkFonts);

  late FormDevice device;
  setUp(() => device = FormDevice());

  group('a phrase', () {
    testWidgets('is heard only when asked, just as it is typed now', (
      tester,
    ) async {
      await device.start(tester);
      await openForm(tester);
      await typeWords(tester, phrase: ' I want  to swim. ');
      expect(device.speech.requests, isEmpty);

      await press(tester, 'choice-hear');
      expect(device.speech.requests, [
        const [SpokenPhrase('I want to swim.', BoardLanguage.english)],
      ]);

      await type(tester, 'choice-phrase-field', 'I want to float.');
      expect(device.speech.requests, hasLength(1));
      await press(tester, 'choice-hear');
      expect(device.speech.spokenPhrases.last, 'I want to float.');
    });

    testWidgets('is said in the chosen voice, volume, and pace', (
      tester,
    ) async {
      const sound = SoundPreferences(
        volume: SpeechVolume.quiet,
        pace: SpeechPace.slower,
        voices: {
          BoardLanguage.english: DeviceVoice(
            name: 'Samantha',
            localeTag: 'en-US',
          ),
        },
      );
      device.preferences.saved = const Preferences(sound: sound);
      await device.start(tester);
      await openForm(tester, editing: 'food');
      await press(tester, 'choice-hear');
      expect(device.speech.sounds, [sound]);
    });

    testWidgets('cannot be heard while it is blank', (tester) async {
      await device.start(tester);
      await openForm(tester);
      expect(isEnabled(tester, 'choice-hear'), isFalse);
      await typeWords(tester, phrase: '   ');
      expect(isEnabled(tester, 'choice-hear'), isFalse);
      await type(tester, 'choice-phrase-field', 'I want to swim.');
      expect(isEnabled(tester, 'choice-hear'), isTrue);
      await type(tester, 'choice-phrase-field', '');
      expect(isEnabled(tester, 'choice-hear'), isFalse);
    });

    testWidgets('is heard without choosing anything on the board or saving '
        'anything', (tester) async {
      await device.start(tester);
      await tester.tap(choiceFinder('help'));
      await tester.pump();
      await openForm(tester, editing: 'food');
      await press(tester, 'choice-hear');
      expect(device.speech.spokenPhrases, hasLength(2));
      expect(boardController(tester).message?.choice.id, 'help');

      // Nothing was changed, so nothing is asked.
      await press(tester, 'choice-cancel');
      expect(isFormOpen(), isFalse);
      expect(boardController(tester).message?.choice.id, 'help');
      expect(device.boards.saveCount, 0);
      expect(device.preferences.saveCount, 0);
    });

    testWidgets('stops when asked, and when the page is left', (tester) async {
      await device.start(tester);
      await openForm(tester, editing: 'food');
      device.speech.pendingSpeech = Completer();
      await press(tester, 'choice-hear');
      expect(buttonText(tester, 'choice-hear'), 'Stop');
      final stops = device.speech.stopCount;
      await press(tester, 'choice-hear');
      expect(device.speech.stopCount, stops + 1);
      expect(buttonText(tester, 'choice-hear'), 'Hear it');

      await press(tester, 'choice-hear');
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(isFormOpen(), isFalse);
      expect(device.speech.stopCount, stops + 2);
    });

    testWidgets('stops when the app is hidden', (tester) async {
      await device.start(tester);
      await openForm(tester, editing: 'food');
      device.speech.pendingSpeech = Completer();
      await press(tester, 'choice-hear');
      final stops = device.speech.stopCount;
      hideApp(tester);
      await tester.pump();
      expect(device.speech.stopCount, greaterThan(stops));
      showApp(tester);
    });

    testWidgets('is said in the language it is typed in', (tester) async {
      device = FormDevice(bilingualLibrary());
      await device.start(tester);
      await openForm(tester);
      await typeWords(tester);
      await typeWords(
        tester,
        label: 'Bơi',
        phrase: 'Con muốn bơi.',
        language: '-vi',
      );
      await press(tester, 'choice-hear-vi');
      await press(tester, 'choice-hear');
      expect(device.speech.requests, [
        const [SpokenPhrase('Con muốn bơi.', BoardLanguage.vietnamese)],
        const [SpokenPhrase('I want to swim.', BoardLanguage.english)],
      ]);
    });
  });

  group('words CareBridge knows in the other language', () {
    setUp(() {
      final library = bilingualLibrary();
      device = FormDevice(
        library.withBoard(
          library.active.copyWith(vietnameseSelf: VietnameseSelf.con),
        ),
      );
    });

    String typed(WidgetTester tester, String key) => tester
        .widget<TextField>(find.byKey(Key(key), skipOffstage: false))
        .controller!
        .text;

    testWidgets('are offered, and filled in only when asked', (tester) async {
      await device.start(tester);
      await openForm(tester);
      await typeWords(tester, label: 'More', phrase: 'I want more.');
      await show(tester, find.byKey(const Key('choice-suggestion-vi')));
      expect(buttonText(tester, 'choice-suggestion-vi'), 'Use “Thêm nữa”');
      expect(typed(tester, 'choice-label-field-vi'), isEmpty);
      expect(typed(tester, 'choice-phrase-field-vi'), isEmpty);

      await press(tester, 'choice-suggestion-vi');
      expect(typed(tester, 'choice-label-field-vi'), 'Thêm nữa');
      // With the word this board uses for "I".
      expect(typed(tester, 'choice-phrase-field-vi'), 'Con muốn thêm nữa.');

      await press(tester, 'picture-kind-none');
      await press(tester, 'choice-save');
      expect(device.saved('custom-1').words, const {
        BoardLanguage.english: ChoiceWords(
          label: 'More',
          phrase: 'I want more.',
        ),
        BoardLanguage.vietnamese: ChoiceWords(
          label: 'Thêm nữa',
          phrase: 'Con muốn thêm nữa.',
        ),
      });
    });

    testWidgets('are offered in English too', (tester) async {
      await device.start(tester);
      await openForm(tester);
      await typeWords(
        tester,
        label: 'Ngưng lại',
        phrase: 'Ngưng lại.',
        language: '-vi',
      );
      await press(tester, 'choice-suggestion');
      expect(typed(tester, 'choice-label-field'), 'Stop');
      expect(typed(tester, 'choice-phrase-field'), 'Stop.');
    });

    testWidgets('are not offered once there are other words, or when '
        'CareBridge does not know any', (tester) async {
      await device.start(tester);
      await openForm(tester);
      await typeWords(tester, label: 'More', phrase: 'I want more.');
      final suggestion = find.byKey(const Key('choice-suggestion-vi'));
      await show(tester, suggestion);
      await type(tester, 'choice-label-field-vi', 'Nữa');
      expect(suggestion, findsNothing);
      await type(tester, 'choice-label-field-vi', '');
      expect(suggestion, findsOneWidget);

      await typeWords(tester);
      await show(tester, find.byKey(const Key('choice-label-field-vi')));
      expect(suggestion, findsNothing);
      expect(find.byKey(const Key('choice-suggestion')), findsNothing);
    });
  });
}
