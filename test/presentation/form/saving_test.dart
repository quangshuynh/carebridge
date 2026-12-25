// What Save keeps, and what the board then shows and says.
import 'dart:async';

import 'package:carebridge/domain/board/board.dart';
import 'package:carebridge/domain/board/board_choice.dart';
import 'package:carebridge/domain/board/board_language.dart';
import 'package:carebridge/presentation/widgets/caregiver_widgets.dart';
import 'package:carebridge/services/speech_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';

import '../../support/board_harness.dart';
import '../../support/sample_boards.dart';
import '../../support/sdk_fonts.dart';
import 'form_harness.dart';

void main() {
  setUpAll(loadSdkFonts);

  late FormDevice device;
  setUp(() => device = FormDevice(bilingualLibrary()));

  /// Fills in everything a choice can have.
  Future<void> fillInAll(WidgetTester tester) async {
    await typeWords(tester);
    await typeWords(
      tester,
      label: 'Bơi',
      phrase: 'Con muốn bơi.',
      language: '-vi',
    );
    await record(tester, language: '-vi');
    await press(tester, 'picture-kind-photo');
    await press(tester, 'photo-take');
    await press(tester, 'photo-whole');
    await press(tester, 'choice-color-teal');
  }

  testWidgets('everything on the form is saved, exactly as picked', (
    tester,
  ) async {
    await device.start(tester);
    await openForm(tester);
    await fillInAll(tester);
    expect(device.boards.saveCount, 0);
    await press(tester, 'choice-save');
    expect(isFormOpen(), isFalse);
    expect(
      device.saved('custom-1'),
      BoardChoice(
        id: 'custom-1',
        words: {
          BoardLanguage.english: const ChoiceWords(
            label: 'Swim',
            phrase: 'I want to swim.',
          ),
          BoardLanguage.vietnamese: ChoiceWords(
            label: 'Bơi',
            phrase: 'Con muốn bơi.',
            recording: sampleRecording,
          ),
        },
        picture: PhotoPicture(samplePhoto, showsWhole: true),
        colorId: 'teal',
      ),
    );
    expect(device.media.files.keys.toSet(), {samplePhoto, sampleRecording});
  });

  testWidgets('changing one thing keeps all the others, and every other '
      'choice', (tester) async {
    device = FormDevice(fullLibrary());
    final before = device.boards.saved!.active;
    final swim = before.byId('custom-1')!;
    await device.start(tester);
    await openForm(tester, editing: 'custom-1');
    await type(tester, 'choice-label-field', 'Pool');
    await press(tester, 'choice-save');
    expect(
      device.boards.saved!.active,
      before.withEdited(
        'custom-1',
        ChoiceDraft(
          words: {
            ...swim.words,
            BoardLanguage.english: const ChoiceWords(
              label: 'Pool',
              phrase: 'I want to go swimming.',
            ),
          },
          picture: swim.picture,
          colorId: swim.colorId,
        ),
      ),
    );
  });

  testWidgets('a new choice goes where the form was opened', (tester) async {
    device = FormDevice(fullLibrary());
    await device.start(tester);
    await openForm(tester, place: const BoardPlace.folder('outside'));
    await typeWords(tester);
    await press(tester, 'picture-kind-none');
    await press(tester, 'choice-save');
    final board = device.boards.saved!.active;
    expect(
      board.byId('outside')!.folder!.choices.last.words[BoardLanguage.english],
      const ChoiceWords(label: 'Swim', phrase: 'I want to swim.'),
    );
  });

  testWidgets('a save that fails says so, and everything is still there to '
      'try again', (tester) async {
    await device.start(tester);
    await openForm(tester);
    await fillInAll(tester);
    device.boards.saveError = StateError('disk full');
    await press(tester, 'choice-save');
    expect(isFormOpen(), isTrue);
    expect(
      status(tester)!.message,
      'This change could not be saved. Nothing changed. Try again.',
    );
    expect(status(tester)!.isProblem, isTrue);
    expect(device.boards.saved!.active.byId('custom-1'), isNull);

    device.boards.saveError = null;
    await press(tester, 'choice-save');
    expect(isFormOpen(), isFalse);
    final saved = device.saved('custom-1');
    expect(saved.picture, PhotoPicture(samplePhoto, showsWhole: true));
    expect(saved.words[BoardLanguage.vietnamese]!.recording, sampleRecording);
  });

  testWidgets('Save pressed again while saving saves once', (tester) async {
    await device.start(tester);
    await openForm(tester, editing: 'food');
    await press(tester, 'choice-color-teal');
    device.boards.pendingSave = Completer();
    await press(tester, 'choice-save');
    await press(tester, 'choice-save');
    expect(isFormOpen(), isTrue);
    expect(status(tester), isNull);
    device.boards.pendingSave!.complete();
    await tester.pumpAndSettle();
    expect(isFormOpen(), isFalse);
    expect(device.boards.saveCount, 1);
    expect(device.saved('food').colorId, 'teal');
  });

  testWidgets('while another change is still saving, Save says so and saves '
      'nothing', (tester) async {
    await device.start(tester);
    await openForm(tester, editing: 'food');
    await press(tester, 'choice-color-teal');
    device.boards.pendingSave = Completer();
    final library = careBridge(tester).library;
    final other = library.edit(
      library.active.id,
      (board) => board.withMoved('drink', 1),
    );
    await press(tester, 'choice-save');
    expect(
      status(tester)!.message,
      'Another change is still saving. Try again.',
    );
    device.boards.pendingSave!.complete();
    await tester.pumpAndSettle();
    expect((await other).isSaved, isTrue);
    expect(isFormOpen(), isTrue);
    expect(device.saved('food').colorId, isNot('teal'));

    await press(tester, 'choice-save');
    expect(isFormOpen(), isFalse);
    expect(device.saved('food').colorId, 'teal');
  });

  testWidgets('a page left while it is being saved closes with the question '
      'it asked', (tester) async {
    await device.start(tester);
    await openForm(tester, editing: 'food');
    await press(tester, 'choice-color-teal');
    device.boards.pendingSave = Completer();
    await press(tester, 'choice-save');
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('discard-confirmation')), findsOneWidget);
    device.boards.pendingSave!.complete();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('discard-confirmation')), findsNothing);
    expect(isFormOpen(), isFalse);
    expect(find.byKey(const Key('communication-grid')), findsOneWidget);
    expect(device.saved('food').colorId, 'teal');
  });

  testWidgets('discarding saves nothing, not even a new photograph or '
      'recording', (tester) async {
    await device.start(tester);
    await openForm(tester);
    await fillInAll(tester);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await answer(tester, 'discard-confirm');
    expect(isFormOpen(), isFalse);
    expect(device.boards.saveCount, 0);
  });

  testWidgets('nor does Save on a page that is already going away', (
    tester,
  ) async {
    await device.start(tester);
    await openForm(tester, editing: 'food');
    await press(tester, 'choice-color-teal');
    final save = find.byKey(const Key('choice-save'));
    await show(tester, save);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('discard-confirm')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    // As a key or switch would, which are not kept waiting.
    tester.widget<CaregiverButton>(save).onPressed!();
    await tester.pumpAndSettle();
    expect(isFormOpen(), isFalse);
    expect(device.boards.saveCount, 0);
  });

  testWidgets('after CareBridge is started again, the photograph is shown and '
      'the familiar voice speaks', (tester) async {
    device.photos.photo = img.encodeJpg(img.Image(width: 6, height: 4));
    await device.start(tester);
    await openForm(tester);
    await fillInAll(tester);
    await press(tester, 'choice-save');
    device.speech.requests.clear();

    await device.start(tester);
    final card = choiceFinder('custom-1');
    final image = find.descendant(of: card, matching: find.byType(Image));
    await tester.runAsync(
      () => precacheImage(
        tester.widget<Image>(image).image,
        tester.element(image),
      ),
    );
    await tester.pumpAndSettle();
    final shown = tester.widget<RawImage>(
      find.descendant(of: card, matching: find.byType(RawImage)),
    );
    expect((shown.image!.width, shown.image!.height), (6, 4));
    expect(shown.fit, BoxFit.contain);
    expect(find.byKey(const Key('photo-missing')), findsNothing);

    await tester.tap(card);
    await tester.pump();
    expect(device.speech.requests, [
      [
        SpokenPhrase(
          'Con muốn bơi.',
          BoardLanguage.vietnamese,
          recording: sampleRecording,
        ),
      ],
    ]);
  });
}
