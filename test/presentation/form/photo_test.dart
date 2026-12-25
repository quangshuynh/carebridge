// A familiar photograph as the picture of a choice, from the camera or the
// device's own photographs.
import 'dart:async';

import 'package:carebridge/domain/board/board_choice.dart';
import 'package:carebridge/domain/board/board_language.dart';
import 'package:carebridge/domain/board/media_ref.dart';
import 'package:carebridge/services/photo_source.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/sample_boards.dart';
import '../../support/sdk_fonts.dart';
import 'form_harness.dart';

const _ready = 'The photograph is ready. Press “Add to board” to keep it.';

void main() {
  setUpAll(loadSdkFonts);

  late FormDevice device;
  setUp(() => device = FormDevice());

  /// Opens a new choice with its words filled in, at the photographs.
  Future<void> openPhotos(WidgetTester tester) async {
    await device.start(tester);
    await openForm(tester);
    await typeWords(tester);
    await press(tester, 'picture-kind-photo');
  }

  /// Opens a choice that has a photograph.
  Future<void> openWithPhoto(WidgetTester tester) async {
    device = FormDevice(
      libraryOf([englishChoice('swim', picture: PhotoPicture(samplePhoto))]),
    );
    await device.media.add(MediaKind.photo, samplePhotoBytes);
    await device.start(tester);
    await openForm(tester, editing: 'swim');
  }

  bool isPreparing() =>
      find.byKey(const Key('photo-preparing')).evaluate().isNotEmpty;

  for (final (button, origin) in [
    ('photo-take', PhotoOrigin.camera),
    ('photo-choose', PhotoOrigin.library),
  ]) {
    testWidgets('one from the ${origin.name} is shown at once and saved with '
        'the choice', (tester) async {
      await openPhotos(tester);
      expect(
        find.text(
          'The photograph is kept on this device, and in any backup you save.',
        ),
        findsOneWidget,
      );
      expect(find.byKey(const Key('photo-fills')), findsNothing);
      expect(device.photos.origins, isEmpty);

      expect(tester.testTextInput.isVisible, isTrue);
      await press(tester, button);
      expect(tester.testTextInput.isVisible, isFalse);
      expect(device.photos.origins, [origin]);
      expect(status(tester)!.message, _ready);
      expect(status(tester)!.isProblem, isFalse);
      expect(await previewedPicture(tester), PhotoPicture(samplePhoto));
      expect(device.boards.saveCount, 0);

      await press(tester, 'choice-save');
      expect(isFormOpen(), isFalse);
      expect(device.saved('custom-1').picture, PhotoPicture(samplePhoto));
      expect(device.media.files, {samplePhoto: samplePhotoBytes});
    });
  }

  testWidgets('it fills the space or is shown whole, as picked', (
    tester,
  ) async {
    await openPhotos(tester);
    await press(tester, 'photo-take');

    bool isPicked(String key) => find
        .descendant(
          of: find.byKey(Key(key)),
          matching: find.byIcon(Icons.radio_button_checked_rounded),
        )
        .evaluate()
        .isNotEmpty;

    await show(tester, find.byKey(const Key('photo-whole')));
    expect(isPicked('photo-fills'), isTrue);
    expect(isPicked('photo-whole'), isFalse);
    await press(tester, 'photo-whole');
    expect(isPicked('photo-fills'), isFalse);
    expect(isPicked('photo-whole'), isTrue);
    expect(
      await previewedPicture(tester),
      PhotoPicture(samplePhoto, showsWhole: true),
    );
    await press(tester, 'choice-save');
    expect(
      device.saved('custom-1').picture,
      PhotoPicture(samplePhoto, showsWhole: true),
    );
  });

  testWidgets('another photograph is shown the same way as the one before', (
    tester,
  ) async {
    await openPhotos(tester);
    await press(tester, 'photo-take');
    await press(tester, 'photo-whole');
    final bytes = Uint8List.fromList([9, 9, 9]);
    device.photos.photo = bytes;
    await press(tester, 'photo-take');
    expect(
      await previewedPicture(tester),
      PhotoPicture(MediaRef.of(MediaKind.photo, bytes), showsWhole: true),
    );
  });

  group('the earlier photograph stays, and nothing else changes,', () {
    Future<void> expectUnchanged(WidgetTester tester) async {
      expect(await previewedPicture(tester), PhotoPicture(samplePhoto));
      expect(device.media.files.keys, [samplePhoto]);
      // Nothing changed, so nothing is asked.
      await press(tester, 'choice-cancel');
      expect(isFormOpen(), isFalse);
      expect(device.boards.saveCount, 0);
    }

    testWidgets('when the caregiver changes their mind, which needs no '
        'message', (tester) async {
      await openWithPhoto(tester);
      device.photos.photo = null;
      await press(tester, 'photo-choose');
      expect(status(tester), isNull);
      await expectUnchanged(tester);
    });

    for (final (name, breakDevice, message)
        in <(String, void Function(FormDevice), String)>[
          (
            'when the camera may not be used, which says how to allow it',
            (device) => device.photos.error = PlatformException(
              code: 'camera_access_denied',
            ),
            'Allow the camera for CareBridge in this device’s settings.',
          ),
          (
            'when a device keeps the camera from everyone',
            (device) => device.photos.error = PlatformException(
              code: 'camera_access_restricted',
            ),
            'Allow the camera for CareBridge in this device’s settings.',
          ),
          (
            'when the camera fails',
            (device) => device.photos.error = PlatformException(
              code: 'no_available_camera',
            ),
            'This photograph could not be used. Try another one.',
          ),
          (
            'when a photograph cannot be read',
            (device) =>
                device.photos.error = const FormatException('not a photo'),
            'This photograph could not be used. Try another one.',
          ),
          (
            'when the device cannot keep it',
            (device) {
              device.photos.photo = Uint8List.fromList([9, 9, 9]);
              device.media.addError = StateError('disk full');
            },
            'The photograph could not be kept. Try again.',
          ),
        ]) {
      testWidgets(name, (tester) async {
        await openWithPhoto(tester);
        breakDevice(device);
        await press(tester, 'photo-take');
        expect(status(tester)!.message, message);
        expect(status(tester)!.isProblem, isTrue);
        expect(isPreparing(), isFalse);
        await expectUnchanged(tester);
      });
    }
  });

  group('while it is being taken and prepared,', () {
    /// Opens a new choice, and the camera.
    Future<void> beginTaking(WidgetTester tester) async {
      await openPhotos(tester);
      expect(isPreparing(), isFalse);
      device.photos.pendingPick = Completer();
      await press(tester, 'photo-take');
      expect(isPreparing(), isTrue);
    }

    Future<void> arrive(WidgetTester tester) async {
      device.photos.pendingPick!.complete();
      await tester.pumpAndSettle();
    }

    testWidgets('the page says so, and keeps everything though the app is '
        'hidden meanwhile', (tester) async {
      await beginTaking(tester);
      expect(find.text('Getting the photograph ready.'), findsOneWidget);
      hideApp(tester);
      await wait(tester, 60);
      showApp(tester);
      await tester.pumpAndSettle();
      await type(tester, 'choice-label-field', 'Pool');
      await press(tester, 'choice-color-teal');

      await arrive(tester);
      expect(isPreparing(), isFalse);
      expect(status(tester)!.message, _ready);
      await press(tester, 'choice-save');
      final saved = device.saved('custom-1');
      expect(saved.words, const {
        BoardLanguage.english: ChoiceWords(
          label: 'Pool',
          phrase: 'I want to swim.',
        ),
      });
      expect(saved.picture, PhotoPicture(samplePhoto));
      expect(saved.colorId, 'teal');
    });

    testWidgets('neither another press nor Save does anything too early', (
      tester,
    ) async {
      await beginTaking(tester);
      await press(tester, 'photo-choose');
      expect(device.photos.origins, [PhotoOrigin.camera]);

      await press(tester, 'choice-save');
      expect(isFormOpen(), isTrue);
      expect(device.boards.saveCount, 0);
      expect(
        status(tester)!.message,
        'The photograph is not ready yet. Try again soon.',
      );
      await arrive(tester);
      expect(status(tester)!.message, _ready);
      await press(tester, 'choice-save');
      expect(isFormOpen(), isFalse);
    });

    testWidgets('another kind can be picked: the photograph is remembered, '
        'but not put in its place', (tester) async {
      await beginTaking(tester);
      await press(tester, 'picture-kind-drawn');
      await press(tester, 'choice-icon-swim');
      await arrive(tester);
      expect(status(tester), isNull);
      expect(await previewedPicture(tester), const IconPicture('swim'));
      await press(tester, 'picture-kind-photo');
      expect(await previewedPicture(tester), PhotoPicture(samplePhoto));
    });

    testWidgets('another kind can be saved without waiting for it', (
      tester,
    ) async {
      await beginTaking(tester);
      await press(tester, 'picture-kind-none');
      await press(tester, 'choice-save');
      expect(isFormOpen(), isFalse);
      expect(device.saved('custom-1').picture, const NoPicture());
      await arrive(tester);
      expect(device.boards.saveCount, 1);
    });

    testWidgets('leaving asks first, and what arrives afterwards changes '
        'nothing', (tester) async {
      await openWithPhoto(tester);
      device.photos.pendingPick = Completer();
      await press(tester, 'photo-choose');
      await press(tester, 'choice-cancel');
      await answer(tester, 'discard-cancel');
      expect(isPreparing(), isTrue);
      await press(tester, 'choice-cancel');
      await answer(tester, 'discard-confirm');
      expect(isFormOpen(), isFalse);
      await arrive(tester);
      expect(device.boards.saveCount, 0);
    });
  });

  testWidgets('one just taken is not lost without asking, even while another '
      'kind is picked', (tester) async {
    device = FormDevice(
      libraryOf([englishChoice('swim', picture: const IconPicture('swim'))]),
    );
    await device.start(tester);
    await openForm(tester, editing: 'swim');
    await press(tester, 'picture-kind-photo');
    await press(tester, 'photo-take');
    await press(tester, 'picture-kind-drawn');
    await press(tester, 'choice-cancel');
    expect(find.byKey(const Key('discard-confirmation')), findsOneWidget);
    await answer(tester, 'discard-cancel');
    expect(isFormOpen(), isTrue);
  });

  testWidgets('a device that cannot take, pick, or keep photographs offers '
      'none, but one made elsewhere stays', (tester) async {
    device = FormDevice(
      libraryOf([englishChoice('swim', picture: PhotoPicture(samplePhoto))]),
    )..hasPhotos = false;
    await device.start(tester);
    await openForm(tester);
    await show(tester, find.byKey(const Key('picture-kind-drawn')));
    expect(find.byKey(const Key('picture-kind-photo')), findsNothing);
    await press(tester, 'choice-cancel');

    await openForm(tester, editing: 'swim');
    await press(tester, 'photo-whole');
    expect(find.byKey(const Key('photo-take')), findsNothing);
    expect(find.byKey(const Key('photo-choose')), findsNothing);
    expect(
      find.text(
        'The photograph is kept on this device, and in any backup you save.',
      ),
      findsNothing,
    );
    await press(tester, 'choice-save');
    expect(
      device.saved('swim').picture,
      PhotoPicture(samplePhoto, showsWhole: true),
    );
  });
}
