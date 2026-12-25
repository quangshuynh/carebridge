// A familiar voice saying what a choice says: recording it, hearing it, and
// everything that can come in between.
import 'dart:async';
import 'dart:typed_data';

import 'package:carebridge/domain/board/board_choice.dart';
import 'package:carebridge/domain/board/board_language.dart';
import 'package:carebridge/domain/board/board_library.dart';
import 'package:carebridge/domain/board/media_ref.dart';
import 'package:carebridge/domain/preferences/preferences.dart';
import 'package:carebridge/presentation/choices/form/voice_level.dart';
import 'package:carebridge/services/speech_service.dart';
import 'package:carebridge/services/voice_recorder.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/sample_boards.dart';
import '../../support/sdk_fonts.dart';
import 'form_harness.dart';

const _inUse = 'This recording is played instead of the device’s voice.';
const _mayNotMatch =
    'The words have changed since this was recorded. It may no longer match '
    'them.';
const _ready = 'The recording is ready. Press “Add to board” to keep it.';
const _interrupted = 'Recording stopped early, so it was not kept.';

const _swim = SpokenPhrase('I want to swim.', BoardLanguage.english);

/// A board with one choice that a familiar voice already says.
BoardLibrary _withRecording() => libraryOf([
  BoardChoice(
    id: 'swim',
    words: {
      BoardLanguage.english: ChoiceWords(
        label: 'Swim',
        phrase: 'I want to swim.',
        recording: sampleRecording,
      ),
    },
    picture: const IconPicture('swim'),
    colorId: 'blue',
  ),
]);

void main() {
  setUpAll(loadSdkFonts);

  late FormDevice device;
  setUp(() => device = FormDevice());

  Future<void> openWithWords(WidgetTester tester) async {
    await device.start(tester);
    await openForm(tester);
    await typeWords(tester);
  }

  Future<void> openWithRecording(WidgetTester tester) async {
    device = FormDevice(_withRecording());
    await device.media.add(MediaKind.recording, sampleRecordingBytes);
    await device.start(tester);
    await openForm(tester, editing: 'swim');
  }

  MediaRef? savedRecording(String id) =>
      device.saved(id).words[BoardLanguage.english]!.recording;

  /// There is no recording to hear or to go back from.
  void expectNothingRecorded(WidgetTester tester, {String language = ''}) {
    expect(isEnabled(tester, 'recording-hear$language'), isFalse);
    expect(isEnabled(tester, 'recording-remove$language'), isFalse);
  }

  testWidgets('a familiar voice is recorded, heard, and saved with the '
      'phrase', (tester) async {
    const quiet = SoundPreferences(volume: SpeechVolume.quiet);
    device.preferences.saved = const Preferences(sound: quiet);
    await openWithWords(tester);
    await show(tester, find.byKey(const Key('recording-button')));
    expect(recordingTexts(tester), [
      'Someone familiar can say this, instead of the device’s voice. '
          'Recordings are kept on this device, and in any backup you save.',
    ]);
    expect(buttonText(tester, 'recording-button'), 'Record a familiar voice');
    expect(find.byKey(const Key('recording-hear')), findsNothing);
    expect(device.recorder.startCount, 0);

    expect(tester.testTextInput.isVisible, isTrue);
    await press(tester, 'recording-button');
    expect(device.recorder.isOpen, isTrue);
    // The keyboard would hide what is happening.
    expect(tester.testTextInput.isVisible, isFalse);
    expect(buttonText(tester, 'recording-button'), 'Stop');
    expectNothingRecorded(tester);
    expect(recordingTexts(tester), [
      'Recording. Say the words now.',
      '15 seconds left',
    ]);
    await wait(tester, 2);
    expect(recordingTexts(tester).last, '13 seconds left');

    await press(tester, 'recording-button');
    expect(device.recorder.isOpen, isFalse);
    expect(status(tester)!.message, _ready);
    expect(status(tester)!.isProblem, isFalse);
    expect(recordingTexts(tester), [_inUse]);
    expect(buttonText(tester, 'recording-button'), 'Record again');
    // It is on the device already, so it can be heard before it is saved.
    expect(device.media.files, {sampleRecording: sampleRecordingBytes});
    await press(tester, 'recording-hear');
    expect(device.speech.requests, [
      [
        SpokenPhrase(
          'I want to swim.',
          BoardLanguage.english,
          recording: sampleRecording,
        ),
      ],
    ]);
    expect(device.speech.sounds, [quiet]);
    // The device's own voice can still be heard as well.
    await press(tester, 'choice-hear');
    expect(device.speech.requests.last, [_swim]);
    expect(device.boards.saveCount, 0);

    await press(tester, 'picture-kind-none');
    await press(tester, 'choice-save');
    expect(isFormOpen(), isFalse);
    expect(savedRecording('custom-1'), sampleRecording);
  });

  testWidgets('one button starts and stops a recording in the same place, and '
      'a second tap by accident does neither', (tester) async {
    for (final textScale in [1.0, 2.0]) {
      device = FormDevice();
      await device.start(tester, textScale: textScale);
      await openForm(tester);
      await typeWords(tester);
      final button = find.byKey(const Key('recording-button'));
      await show(tester, button);
      final place = tester.getRect(button);
      expect(place.height, greaterThanOrEqualTo(72));

      await tester.tapAt(place.center);
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tapAt(place.center);
      await tester.pump(const Duration(milliseconds: 200));
      expect(device.recorder.isOpen, isTrue);
      expect(tester.getRect(button), place);
      await wait(tester);
      expect(tester.getRect(button), place);

      await tester.tapAt(place.center);
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tapAt(place.center);
      await tester.pump(const Duration(milliseconds: 200));
      expect(device.recorder.isOpen, isFalse);
      expect(device.recorder.startCount, 1);
      expect(tester.getRect(button), place);
      expect(status(tester)!.message, _ready);
      await wait(tester);
    }
  });

  testWidgets('after 15 seconds the microphone closes and what was said is '
      'kept', (tester) async {
    await openWithWords(tester);
    await press(tester, 'recording-button');
    await wait(tester, 14);
    expect(recordingTexts(tester).last, '1 second left');
    expect(device.recorder.isOpen, isTrue);
    await wait(tester);
    expect(device.recorder.isOpen, isFalse);
    expect(
      status(tester)!.message,
      'The 15 seconds are over. Press “Add to board” to keep the recording.',
    );
    expect(status(tester)!.isProblem, isFalse);
    expect(recordingTexts(tester), [_inUse]);
    expect(device.media.files.keys, [sampleRecording]);
  });

  testWidgets('a microphone that may not be used says how to allow it', (
    tester,
  ) async {
    device.recorder.answer = RecordingStart.notAllowed;
    await openWithWords(tester);
    await press(tester, 'recording-button');
    expect(
      status(tester)!.message,
      'Allow the microphone for CareBridge in this device’s settings.',
    );
    expect(status(tester)!.isProblem, isTrue);
    expect(buttonText(tester, 'recording-button'), 'Record a familiar voice');
    expectNothingRecorded(tester);

    // Once it is allowed, the same button records.
    device.recorder.answer = RecordingStart.started;
    await wait(tester);
    await record(tester);
    expect(status(tester)!.message, _ready);
  });

  for (final (name, breakDevice, message)
      in <(String, void Function(FormDevice), String)>[
        (
          'the microphone fails',
          (device) => device.recorder.answer = RecordingStart.failed,
          'The microphone could not be used. Try again.',
        ),
        (
          'nothing was recorded',
          (device) => device.recorder.recording = null,
          'Nothing was recorded. Try again.',
        ),
        (
          'the device cannot keep it',
          (device) => device.media.addError = StateError('disk full'),
          'The recording could not be kept. Try again.',
        ),
      ]) {
    testWidgets('when $name, the earlier recording stays', (tester) async {
      await openWithRecording(tester);
      breakDevice(device);
      await press(tester, 'recording-button');
      await wait(tester);
      if (device.recorder.isOpen) await press(tester, 'recording-button');
      expect(status(tester)!.message, message);
      expect(status(tester)!.isProblem, isTrue);
      expect(device.recorder.isOpen, isFalse);
      expect(recordingTexts(tester), [_inUse]);
      await press(tester, 'recording-hear');
      expect(device.speech.requests.single.single.recording, sampleRecording);
      // Nothing changed, so nothing is asked.
      await press(tester, 'choice-cancel');
      expect(isFormOpen(), isFalse);
    });
  }

  testWidgets('a good new recording takes the place of the earlier one', (
    tester,
  ) async {
    await openWithRecording(tester);
    final bytes = Uint8List.fromList([9, 9, 9]);
    device.recorder.recording = bytes;
    await record(tester);
    await press(tester, 'choice-save');
    expect(savedRecording('swim'), MediaRef.of(MediaKind.recording, bytes));
  });

  testWidgets('hiding the app ends a recording without keeping it', (
    tester,
  ) async {
    await openWithWords(tester);
    await press(tester, 'recording-button');
    await wait(tester);
    hideApp(tester);
    await tester.pump();
    expect(device.recorder.isOpen, isFalse);
    showApp(tester);
    await tester.pumpAndSettle();
    expect(status(tester)!.message, _interrupted);
    expect(device.media.files, isEmpty);
    await show(tester, find.byKey(const Key('recording-button')));
    expect(buttonText(tester, 'recording-button'), 'Record a familiar voice');
    expectNothingRecorded(tester);
  });

  testWidgets('leaving the page ends a recording without keeping it', (
    tester,
  ) async {
    await openWithRecording(tester);
    device.recorder.recording = Uint8List.fromList([9, 9, 9]);
    await press(tester, 'recording-button');
    await wait(tester);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(isFormOpen(), isFalse);
    expect(device.recorder.isOpen, isFalse);
    expect(device.media.files.keys, [sampleRecording]);
    expect(device.boards.saveCount, 0);
  });

  testWidgets('being asked about leaving ends a recording too', (tester) async {
    await openWithWords(tester);
    await press(tester, 'recording-button');
    await wait(tester);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(device.recorder.isOpen, isFalse);
    await answer(tester, 'discard-cancel');
    expect(status(tester)!.message, _interrupted);
    expect(device.media.files, isEmpty);
  });

  testWidgets('leaving while the microphone is still being opened never '
      'records', (tester) async {
    await openWithRecording(tester);
    device.recorder.pendingStart = Completer();
    await press(tester, 'recording-button');
    expect(recordingTexts(tester).first, 'Getting the microphone ready.');
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(isFormOpen(), isFalse);
    device.recorder.pendingStart!.complete();
    await wait(tester);
    expect(device.recorder.isOpen, isFalse);
    expect(device.media.files.keys, [sampleRecording]);
  });

  testWidgets('hearing something ends a recording, and is heard only once the '
      'microphone is closed', (tester) async {
    await openWithWords(tester);
    await press(tester, 'recording-button');
    await wait(tester);
    device.recorder.pendingClose = Completer();
    await press(tester, 'choice-hear');
    expect(device.recorder.isOpen, isTrue);
    expect(device.speech.requests, isEmpty);

    device.recorder.pendingClose!.complete();
    await tester.pumpAndSettle();
    expect(device.recorder.isOpen, isFalse);
    expect(device.speech.requests, [
      [_swim],
    ]);
    expect(status(tester)!.message, _interrupted);
    expect(device.media.files, isEmpty);
  });

  testWidgets('what is asked to be heard and stopped at once is never said', (
    tester,
  ) async {
    await openWithWords(tester);
    await press(tester, 'recording-button');
    await wait(tester);
    device.recorder.pendingClose = Completer();
    await press(tester, 'choice-hear');
    await press(tester, 'choice-hear');
    device.recorder.pendingClose!.complete();
    await tester.pumpAndSettle();
    expect(device.speech.requests, isEmpty);
    expect(buttonText(tester, 'choice-hear'), 'Hear it');
  });

  testWidgets('CareBridge is silent before the microphone opens', (
    tester,
  ) async {
    await openWithWords(tester);
    device.speech.pendingSpeech = Completer();
    await press(tester, 'choice-hear');
    final stops = device.speech.stopCount;
    device.recorder.pendingStart = Completer();
    await press(tester, 'recording-button');
    expect(device.speech.stopCount, stops + 1);
    expect(device.recorder.isOpen, isFalse);
    device.recorder.pendingStart!.complete();
    await tester.pump();
    expect(device.recorder.isOpen, isTrue);
  });

  testWidgets('a device that cannot stop speaking still records', (
    tester,
  ) async {
    await openWithWords(tester);
    device.speech.error = StateError('no engine');
    await record(tester);
    expect(status(tester)!.message, _ready);
  });

  testWidgets('taking a photograph ends a recording', (tester) async {
    await openWithWords(tester);
    await press(tester, 'picture-kind-photo');
    await press(tester, 'recording-button');
    await wait(tester);
    device.photos.pendingPick = Completer();
    await press(tester, 'photo-take');
    expect(device.recorder.isOpen, isFalse);
    expect(device.media.files, isEmpty);
    device.photos.pendingPick!.complete();
    await tester.pumpAndSettle();
  });

  testWidgets('Save ends a recording so that it can be heard first', (
    tester,
  ) async {
    await openWithRecording(tester);
    final bytes = Uint8List.fromList([9, 9, 9]);
    device.recorder.recording = bytes;
    await press(tester, 'recording-button');
    await wait(tester);
    await press(tester, 'choice-save');
    expect(device.recorder.isOpen, isFalse);
    expect(isFormOpen(), isTrue);
    expect(device.boards.saveCount, 0);
    expect(
      status(tester)!.message,
      'The recording is ready. Press “Save changes” to keep it.',
    );

    await press(tester, 'choice-save');
    expect(isFormOpen(), isFalse);
    expect(savedRecording('swim'), MediaRef.of(MediaKind.recording, bytes));
  });

  testWidgets('other words keep the recording and say that it may not match '
      'them', (tester) async {
    await openWithRecording(tester);
    await type(tester, 'choice-label-field', 'Pool');
    await show(tester, find.byKey(const Key('recording-button')));
    expect(recordingTexts(tester), [_inUse]);

    await type(tester, 'choice-phrase-field', 'I want to go to the pool.');
    await show(tester, find.byKey(const Key('recording-button')));
    expect(recordingTexts(tester), [_mayNotMatch]);
    await type(tester, 'choice-phrase-field', 'I want to swim.');
    expect(recordingTexts(tester), [_inUse]);

    await type(tester, 'choice-phrase-field', 'I want to go to the pool.');
    await press(tester, 'choice-save');
    expect(
      device.saved('swim').words[BoardLanguage.english],
      ChoiceWords(
        label: 'Pool',
        phrase: 'I want to go to the pool.',
        recording: sampleRecording,
      ),
    );
  });

  testWidgets('recording the new words makes them match again', (tester) async {
    await openWithRecording(tester);
    await type(tester, 'choice-phrase-field', 'I want to go to the pool.');
    await record(tester);
    expect(recordingTexts(tester), [_inUse]);
  });

  testWidgets('words changed while they are recorded may not match either', (
    tester,
  ) async {
    await openWithWords(tester);
    await press(tester, 'recording-button');
    await wait(tester);
    await type(tester, 'choice-phrase-field', 'I want to go to the pool.');
    await press(tester, 'recording-button');
    expect(recordingTexts(tester), [_mayNotMatch]);
  });

  testWidgets('going back to the device’s voice asks first', (tester) async {
    await openWithRecording(tester);
    await press(tester, 'recording-remove');
    expect(
      find.text(
        'The recording of “I want to swim.” is removed when this choice is '
        'saved.',
      ),
      findsOneWidget,
    );
    await answer(tester, 'recording-remove-cancel');
    expect(recordingTexts(tester), [_inUse]);

    await press(tester, 'recording-remove');
    await answer(tester, 'recording-remove-confirm');
    expect(
      status(tester)!.message,
      'The device’s voice is used again. Press “Save changes” to keep it so.',
    );
    expectNothingRecorded(tester);
    expect(savedRecording('swim'), sampleRecording);
    // Undoing brings it back, so the file itself stays.
    expect(device.media.files.keys, [sampleRecording]);

    await press(tester, 'choice-save');
    expect(savedRecording('swim'), isNull);
  });

  testWidgets('there is nothing to record without words, and a recording is '
      'not kept without any', (tester) async {
    device = FormDevice(
      libraryOf([]).withBoard(
        boardOf([
          BoardChoice(
            id: 'swim',
            words: {
              BoardLanguage.english: ChoiceWords(
                label: 'Swim',
                phrase: 'I want to swim.',
                recording: sampleRecording,
              ),
              BoardLanguage.vietnamese: const ChoiceWords(
                label: 'Bơi',
                phrase: 'Con muốn bơi.',
              ),
            },
            picture: const NoPicture(),
            colorId: 'blue',
          ),
        ], languages: bothLanguages),
      ),
    );
    await device.start(tester);
    await openForm(tester);
    await show(tester, find.byKey(const Key('recording-button-vi')));
    expect(isEnabled(tester, 'recording-button-vi'), isFalse);
    // Where recordings stay is said once, before the first one is made.
    expect(recordingTexts(tester, language: '-vi'), [
      'First enter what CareBridge says. Then someone can record it. '
          'Recordings are kept on this device, and in any backup you save.',
    ]);
    await show(tester, find.byKey(const Key('recording-button')));
    expect(recordingTexts(tester), [
      'First enter what CareBridge says. Then someone can record it.',
    ]);
    await press(tester, 'choice-cancel');

    await openForm(tester, editing: 'swim');
    await typeWords(tester, label: '', phrase: '');
    await show(tester, find.byKey(const Key('recording-button')));
    expect(recordingTexts(tester), [
      'Without words, this recording is not kept.',
    ]);
    expect(isEnabled(tester, 'recording-button'), isFalse);
    await press(tester, 'choice-save');
    expect(device.saved('swim').words, const {
      BoardLanguage.vietnamese: ChoiceWords(
        label: 'Bơi',
        phrase: 'Con muốn bơi.',
      ),
    });
  });

  testWidgets('each language has its own recording, one at a time', (
    tester,
  ) async {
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
    await press(tester, 'recording-button-vi');
    await wait(tester);
    // Starting the other one ends this one.
    await press(tester, 'recording-button');
    await wait(tester);
    expect(device.recorder.startCount, 2);
    expect(device.recorder.isOpen, isTrue);
    expect(buttonText(tester, 'recording-button'), 'Stop');
    expect(status(tester), isNull);
    await press(tester, 'recording-button');
    await show(tester, find.byKey(const Key('recording-button-vi')));
    expectNothingRecorded(tester, language: '-vi');
    expect(
      buttonText(tester, 'recording-button-vi'),
      'Record a familiar voice',
    );

    await press(tester, 'picture-kind-none');
    await press(tester, 'choice-save');
    final words = device.saved('custom-1').words;
    expect(words[BoardLanguage.english]!.recording, sampleRecording);
    expect(words[BoardLanguage.vietnamese]!.recording, isNull);
  });

  testWidgets('a device without a microphone offers no recording, but one '
      'made elsewhere can be heard and removed', (tester) async {
    device = FormDevice(_withRecording())..hasMicrophone = false;
    await device.start(tester);
    await openForm(tester);
    await typeWords(tester);
    expect(find.byKey(const Key('recording-stage')), findsNothing);
    expect(find.byKey(const Key('recording-button')), findsNothing);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await answer(tester, 'discard-confirm');

    await openForm(tester, editing: 'swim');
    await press(tester, 'recording-hear');
    expect(find.byKey(const Key('recording-button')), findsNothing);
    expect(device.speech.requests.single.single.recording, sampleRecording);
    await press(tester, 'recording-remove');
    await answer(tester, 'recording-remove-confirm');
    await press(tester, 'choice-save');
    expect(savedRecording('swim'), isNull);
  });

  group('the level', () {
    int bars(WidgetTester tester) => find
        .descendant(
          of: find.byType(VoiceLevel),
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is Container &&
                widget.constraints?.maxHeight == VoiceLevel.size.height,
          ),
        )
        .evaluate()
        .length;

    Future<List<int>> hear(WidgetTester tester, List<double> levels) async {
      final shown = <int>[];
      for (final level in levels) {
        device.recorder.hear(level);
        await tester.pumpAndSettle();
        shown.add(bars(tester));
      }
      return shown;
    }

    testWidgets('is drawn as more bars the louder the voice is', (
      tester,
    ) async {
      await openWithWords(tester);
      await press(tester, 'recording-button');
      expect(bars(tester), 0);
      expect(await hear(tester, [0.5, 1, 0.25, 0]), [6, 12, 3, 0]);
      await wait(tester);
      await press(tester, 'recording-button');
    });

    testWidgets('stays at the loudest when the device reduces motion', (
      tester,
    ) async {
      await device.start(tester, disableAnimations: true);
      await openForm(tester);
      await typeWords(tester);
      await press(tester, 'recording-button');
      expect(await hear(tester, [0.5, 0.25, 0.75, 0]), [6, 6, 9, 9]);
      await wait(tester);
      await press(tester, 'recording-button');
      // Another recording begins in silence again.
      await wait(tester);
      await press(tester, 'recording-button');
      expect(bars(tester), 0);
      await wait(tester);
      await press(tester, 'recording-button');
    });
  });
}
