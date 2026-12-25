// The form on every screen: readable, large enough to press, and still under
// the finger. Also with a screen reader and with a keyboard.
import 'dart:async';
import 'dart:math' as math;

import 'package:carebridge/domain/board/board_choice.dart';
import 'package:carebridge/domain/board/board_language.dart';
import 'package:carebridge/domain/board/board_text.dart';
import 'package:carebridge/domain/board/vietnamese_self.dart';
import 'package:carebridge/domain/preferences/preferences.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/editor_harness.dart';
import '../../support/sample_boards.dart';
import '../../support/sdk_fonts.dart';
import 'form_harness.dart';

/// Pages scroll in another way on each.
const _devices = TargetPlatformVariant({
  TargetPlatform.android,
  TargetPlatform.iOS,
});

/// Words whose suggestion in Vietnamese is one of the longest.
const _notHere = (
  label: 'It’s not here',
  phrase: 'What I want to say is not here.',
);

/// Fails where a word below [finder] is broken or cut off.
void _expectWholeWords(WidgetTester tester, Finder finder, String state) {
  final texts = find.descendant(of: finder, matching: find.byType(RichText));
  for (final text in tester.renderObjectList<RenderParagraph>(texts)) {
    final words = '$state: ${text.text.toPlainText()}';
    expect(text.didExceedMaxLines, isFalse, reason: words);
    expect(
      text.getMaxIntrinsicHeight(text.size.width),
      lessThanOrEqualTo(text.size.height + 1),
      reason: words,
    );
    final widest = TextPainter(
      // Buttons name no font, and the one of the tests is far wider.
      text: TextSpan(
        style: const TextStyle(fontFamily: 'Roboto'),
        children: [text.text],
      ),
      textDirection: text.textDirection,
      textScaler: text.textScaler,
    )..layout();
    expect(
      widest.minIntrinsicWidth,
      lessThanOrEqualTo(text.constraints.maxWidth + 1),
      reason: words,
    );
    widest.dispose();
  }
}

/// Fails where a control on the form is too small for a finger.
void _expectLargeTargets(WidgetTester tester, String state) {
  final controls = inList(
    formList,
    find.byWidgetPredicate(
      (widget) => widget is InkWell || widget is TextField,
    ),
  );
  for (final control in controls.evaluate()) {
    expect(
      control.size!.shortestSide,
      greaterThanOrEqualTo(56),
      reason: '$state: ${control.widget}',
    );
  }
}

/// Goes over the whole form, from its top to its end.
Future<void> _expectUsable(WidgetTester tester, String state) async {
  final page = pagePosition(tester)..jumpTo(0);
  await tester.pumpAndSettle();
  while (true) {
    _expectWholeWords(tester, find.byType(Scaffold).last, state);
    _expectLargeTargets(tester, state);
    if (page.pixels >= page.maxScrollExtent) return;
    page.jumpTo(
      math.min(page.pixels + page.viewportDimension, page.maxScrollExtent),
    );
    await tester.pumpAndSettle();
  }
}

void main() {
  setUpAll(loadSdkFonts);

  late FormDevice device;
  setUp(() {
    final library = bilingualLibrary();
    device = FormDevice(
      library.withBoard(
        library.active.copyWith(vietnameseSelf: VietnameseSelf.con),
      ),
    );
  });

  for (final (name, size, textScale) in [
    ('phone', const Size(390, 844), 1.0),
    ('small phone with large text', const Size(320, 568), 2.0),
    ('phone on its side', const Size(844, 390), 1.0),
    ('tablet', const Size(1024, 1366), 1.0),
  ]) {
    for (final menu in [MenuLanguage.english, MenuLanguage.vietnamese]) {
      testWidgets('on a $name in ${menu.language!.ownName}, every word can be '
          'read and every control pressed', (tester) async {
        device.preferences.saved = Preferences(menuLanguage: menu);
        await device.start(tester, size: size, textScale: textScale);
        await openForm(tester);
        await _expectUsable(tester, 'new');
        await press(tester, 'choice-save');
        await _expectUsable(tester, 'refused');

        await press(tester, 'picture-kind-none');
        await typeWords(tester, label: _notHere.label, phrase: _notHere.phrase);
        await _expectUsable(tester, 'suggested');
        await press(tester, 'choice-suggestion-vi');
        await _expectUsable(tester, 'words only');

        await press(tester, 'recording-button-vi');
        await _expectUsable(tester, 'recording');
        await press(tester, 'recording-button-vi');
        await _expectUsable(tester, 'recorded');
        await press(tester, 'recording-remove-vi');
        _expectWholeWords(tester, find.byType(AlertDialog), 'removing');
        await answer(tester, 'recording-remove-cancel');
        await type(tester, 'choice-phrase-field-vi', 'Con muốn nữa.');
        await _expectUsable(tester, 'reworded');

        await press(tester, 'picture-kind-photo');
        device.photos.error = PlatformException(code: 'camera_access_denied');
        await press(tester, 'photo-take');
        await _expectUsable(tester, 'no camera');
        device.photos.error = null;
        await press(tester, 'photo-choose');
        await _expectUsable(tester, 'photograph');
        await press(tester, 'picture-kind-symbol');
        await type(tester, 'picture-symbol-field', 'A');
        await _expectUsable(tester, 'letter');

        await press(tester, 'choice-save');
        expect(isFormOpen(), isFalse);
      });
    }
  }

  group('nothing moves under the finger', () {
    /// Presses [key] where it is, and expects to find it there afterwards.
    Future<void> expectStill(WidgetTester tester, String key) async {
      final finder = find.byKey(Key(key));
      final place = tester.getRect(finder);
      await tester.tapAt(place.center);
      await tester.pumpAndSettle();
      expect(tester.getRect(finder), place, reason: key);
    }

    testWidgets('while typing, however many characters', (tester) async {
      await device.start(tester, textScale: 1.3);
      await openForm(tester);
      final field = find.byKey(const Key('choice-phrase-field'));
      final below = find.byKey(const Key('choice-hear'));
      await show(tester, field);
      // The count is behind the name, so it may never need another line. The
      // English one is the second.
      final count = tester.renderObject<RenderBox>(
        find
            .textContaining(
              '/${BoardLimits.maxPhraseLength}',
              findRichText: true,
            )
            .last,
      );
      double countWidth() => count.getMaxIntrinsicWidth(double.infinity);
      final places = (tester.getRect(field), tester.getRect(below));
      final width = countWidth();
      for (final phrase in ['', 'Swim', 'Swimming!!', 'I want to swim now.']) {
        await tester.enterText(field, phrase);
        await tester.pumpAndSettle();
        expect((tester.getRect(field), tester.getRect(below)), places);
        expect(countWidth(), moreOrLessEquals(width, epsilon: 1));
      }
    });

    testWidgets('when Save is refused, and when what was missing is filled '
        'in', (tester) async {
      await device.start(tester);
      await openForm(tester);
      // As far down as it goes, where a message takes the place of the page.
      await show(tester, find.byKey(const Key('choice-cancel')));
      await expectStill(tester, 'choice-save');
      expect(status(tester), isNotNull);
      await show(tester, find.byKey(const Key('choice-cancel')));
      await expectStill(tester, 'choice-color-pink');
      expect(status(tester), isNotNull);

      await press(tester, 'choice-icon-swim');
      await expectStill(tester, 'choice-icon-tree');
      await typeWords(tester);
      expect(status(tester), isNull);
    });

    for (final (name, size, textScale) in [
      ('phone', const Size(390, 844), 1.0),
      ('small phone with large text', const Size(320, 568), 2.0),
    ]) {
      testWidgets('when words are suggested above what someone types on a '
          '$name', (tester) async {
        await device.start(tester, size: size, textScale: textScale);
        await openForm(tester);
        await typeWords(tester, label: _notHere.label, phrase: 'What');
        final field = find.byKey(const Key('choice-phrase-field'));
        // Above the top of the screen.
        final suggestion = find.byKey(
          const Key('choice-suggestion-vi'),
          skipOffstage: false,
        );
        await show(tester, field);
        expect(suggestion, findsNothing);
        final place = tester.getTopLeft(field);
        for (final (phrase, isKnown) in [
          (_notHere.phrase, true),
          ('What I want', false),
        ]) {
          await tester.enterText(field, phrase);
          await tester.pumpAndSettle();
          expect(suggestion, isKnown ? findsOneWidget : findsNothing);
          expect(tester.getTopLeft(field), place);
        }
      });
    }

    testWidgets('when a photograph is asked for, and when it arrives or cannot '
        'be used', (tester) async {
      await device.start(tester);
      await openForm(tester);
      await typeWords(tester);
      await press(tester, 'picture-kind-photo');
      final save = find.byKey(const Key('choice-save'));
      for (final error in [const FormatException('not a photo'), null]) {
        device.photos
          ..error = error
          ..pendingPick = Completer();
        await show(tester, find.byKey(const Key('photo-take')));
        await expectStill(tester, 'photo-take');
        // Pressed too early, so it is about to be pressed again.
        await press(tester, 'choice-save');
        final place = tester.getRect(save);
        device.photos.pendingPick!.complete();
        await tester.pumpAndSettle();
        expect(status(tester)!.isProblem, error != null);
        expect(tester.getRect(save), place);
      }
      await show(tester, find.byKey(const Key('photo-whole')));
      await expectStill(tester, 'photo-whole');
      await expectStill(tester, 'photo-fills');
    });

    testWidgets('and no empty space is left when no photograph was picked', (
      tester,
    ) async {
      await device.start(tester);
      await openForm(tester);
      await press(tester, 'picture-kind-photo');
      final length = pagePosition(tester).maxScrollExtent;
      device.photos.photo = null;
      await press(tester, 'photo-choose');
      expect(device.photos.origins, hasLength(1));
      expect(pagePosition(tester).maxScrollExtent, length);
    });

    testWidgets('when a recording begins, and when something further down ends '
        'it', (tester) async {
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
      await show(tester, find.byKey(const Key('recording-button')));
      await expectStill(tester, 'recording-button');
      expect(buttonText(tester, 'recording-button'), 'Stop');
      await wait(tester);

      await show(tester, find.byKey(const Key('choice-save')));
      await expectStill(tester, 'choice-save');
      expect(device.recorder.isOpen, isFalse);
      expect(device.media.files.keys, [sampleRecording]);
    });

    for (final size in const [Size(1024, 1366), Size(1366, 1024)]) {
      testWidgets('when another kind of picture makes the page shorter on a '
          '${size.width.toInt()} wide tablet', (tester) async {
        await device.start(tester, size: size);
        await openForm(tester);
        final options = find.byKey(const Key('picture-kind-none'));
        await show(tester, options);
        final page = pagePosition(tester);
        // At the top of the screen, with only pictures below.
        page.jumpTo(page.pixels + tester.getTopLeft(options).dy - 100);
        await tester.pumpAndSettle();
        for (final kind in ['none', 'symbol', 'photo', 'none', 'drawn']) {
          await expectStill(tester, 'picture-kind-$kind');
        }

        // The empty space below goes away with the next scroll.
        await expectStill(tester, 'picture-kind-none');
        expect(page.pixels, greaterThan(page.maxScrollExtent));
        await tester.fling(find.byKey(formList), const Offset(0, 40), 800);
        await tester.pumpAndSettle();
        expect(page.pixels, lessThanOrEqualTo(page.maxScrollExtent));
      }, variant: _devices);
    }

    testWidgets('but turning the device at the end of the page shows its end '
        'again', (tester) async {
      await device.start(tester);
      await openForm(tester);
      await show(tester, find.byKey(const Key('choice-cancel')));
      tester.view.physicalSize = const Size(844, 390);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('choice-save')).hitTestable(), findsOne);
      expect(find.byKey(const Key('choice-cancel')).hitTestable(), findsOne);
    }, variant: _devices);

    testWidgets('and the keyboard makes room as soon as the page is scrolled', (
      tester,
    ) async {
      await device.start(tester);
      await openForm(tester);
      await type(tester, 'choice-label-field-vi', 'Bơi');
      expect(tester.testTextInput.isVisible, isTrue);
      await tester.drag(find.byKey(formList), const Offset(0, -200));
      await tester.pumpAndSettle();
      expect(tester.testTextInput.isVisible, isFalse);
    });

    testWidgets('and a long phrase still fills its field after part of it is '
        'deleted', (tester) async {
      await device.start(tester);
      await openForm(tester);
      await type(tester, 'choice-phrase-field', 'Swimming pool. ' * 10);
      final field = find.byKey(const Key('choice-phrase-field'));
      final text = tester
          .state<ScrollableState>(
            find.descendant(of: field, matching: find.byType(Scrollable)),
          )
          .position;
      expect(text.pixels, greaterThan(0));
      for (final shorter in ['Swimming pool. ' * 8, 'Pool.']) {
        await tester.enterText(field, shorter);
        await tester.pumpAndSettle();
        expect(text.pixels, lessThanOrEqualTo(text.maxScrollExtent));
      }
    });
  });

  group('a screen reader', () {
    testWidgets('names each field with its language, and says what is wrong '
        'or how much still fits', (tester) async {
      final semantics = tester.ensureSemantics();
      await device.start(tester);
      await openForm(tester);

      Future<void> expectField(String key, String label, String hint) async {
        final field = find.byKey(Key(key));
        await show(tester, field);
        expect(
          tester.getSemantics(field),
          isSemantics(label: label, hint: hint, isTextField: true),
        );
      }

      await expectField(
        'choice-label-field-vi',
        'Words on the button (Tiếng Việt)',
        '24 characters remaining',
      );
      await type(tester, 'choice-phrase-field', 'Hi.');
      await expectField(
        'choice-phrase-field',
        'What CareBridge says (English)',
        '147 characters remaining',
      );
      await press(tester, 'choice-save');
      await expectField(
        'choice-label-field',
        'Words on the button (English)',
        'Enter the words for the button.',
      );
      semantics.dispose();
    });

    testWidgets('hears each picture, photograph, and kind by name, and which '
        'is picked', (tester) async {
      final semantics = tester.ensureSemantics();
      await device.start(tester);
      await openForm(tester);

      Future<void> expectPicked(
        String key,
        String label, {
        required bool isPicked,
      }) async {
        final finder = find.byKey(Key(key));
        await show(tester, finder);
        expect(
          tester.getSemantics(finder),
          isSemantics(
            label: label,
            isButton: true,
            isSelected: isPicked,
            isInMutuallyExclusiveGroup: true,
            hasTapAction: true,
          ),
        );
      }

      await expectPicked(
        'choice-icon-swim',
        'Person swimming',
        isPicked: false,
      );
      tester.semantics.tap(find.semantics.byLabel('Person swimming'));
      await tester.pumpAndSettle();
      await expectPicked('choice-icon-swim', 'Person swimming', isPicked: true);
      await expectPicked('picture-kind-drawn', 'Drawn picture', isPicked: true);
      await press(tester, 'picture-kind-photo');
      await expectPicked('picture-kind-photo', 'Photograph', isPicked: true);
      await press(tester, 'photo-take');
      await expectPicked('photo-fills', 'Fill the space', isPicked: true);
      await expectPicked('photo-whole', 'Whole photo', isPicked: false);
      semantics.dispose();
    });

    testWidgets('says nothing by itself while recording, and what came of it '
        'afterwards', (tester) async {
      final semantics = tester.ensureSemantics();
      await device.start(tester);
      await openForm(tester);
      await typeWords(tester);
      await press(tester, 'recording-button');

      Iterable<String> announced() => find.semantics
          .byPredicate((node) => node.flagsCollection.isLiveRegion)
          .evaluate()
          .map((node) => node.label);
      expect(announced(), isEmpty);
      expect(
        find.semantics.byLabel(RegExp('Recording. Say the words now.')),
        findsOne,
      );
      await wait(tester);
      await press(tester, 'recording-button');
      expect(announced(), [
        'The recording is ready. Press “Add to board” to keep it.',
      ]);
      semantics.dispose();
    });
  });

  testWidgets('a keyboard or a switch can do all of it, without losing its '
      'place', (tester) async {
    await device.start(tester);
    await openForm(tester);

    bool isAt(String key) {
      final focus = FocusManager.instance.primaryFocus?.context;
      return focus != null &&
          find
              .descendant(
                of: find.byKey(Key(key)),
                matching: find.byElementPredicate((e) => e == focus),
                matchRoot: true,
              )
              .evaluate()
              .isNotEmpty;
    }

    Future<void> goTo(String key) async {
      for (var step = 0; step < 40 && !isAt(key); step++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pumpAndSettle();
      }
      expect(isAt(key), isTrue, reason: key);
    }

    Future<void> enter(String key) async {
      await goTo(key);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
    }

    for (final (key, text) in [
      ('choice-label-field-vi', 'Thêm nữa'),
      ('choice-phrase-field-vi', 'Con muốn thêm nữa.'),
    ]) {
      await goTo(key);
      await tester.enterText(find.byKey(Key(key)), text);
      await tester.pumpAndSettle();
    }
    await enter('recording-button-vi');
    expect(device.recorder.isOpen, isTrue);
    expect(isAt('recording-button-vi'), isTrue);
    await wait(tester);
    await enter('recording-button-vi');
    expect(device.recorder.isOpen, isFalse);
    expect(isAt('recording-button-vi'), isTrue);
    await enter('choice-suggestion');
    expect(isAt('choice-phrase-field'), isTrue);
    await enter('picture-kind-photo');
    await enter('photo-choose');
    expect(isAt('photo-choose'), isTrue);
    await enter('photo-whole');
    await enter('choice-color-teal');
    await enter('choice-save');
    expect(isFormOpen(), isFalse);
    expect(
      device.saved('custom-1'),
      BoardChoice(
        id: 'custom-1',
        words: {
          BoardLanguage.vietnamese: ChoiceWords(
            label: 'Thêm nữa',
            phrase: 'Con muốn thêm nữa.',
            recording: sampleRecording,
          ),
          BoardLanguage.english: const ChoiceWords(
            label: 'More',
            phrase: 'I want more.',
          ),
        },
        picture: PhotoPicture(samplePhoto, showsWhole: true),
        colorId: 'teal',
      ),
    );
  });

  testWidgets('what is picked is marked by more than its color, also with '
      'high contrast', (tester) async {
    for (final highContrast in [false, true]) {
      await device.start(tester, systemHighContrast: highContrast);
      await openForm(tester);
      await press(tester, 'choice-icon-swim');

      double border(String key) {
        final tile = tester.widget<Material>(
          find
              .ancestor(
                of: find.byKey(Key(key)),
                matching: find.byType(Material),
              )
              .first,
        );
        return (tile.shape! as OutlinedBorder).side.width;
      }

      expect(
        border('choice-icon-swim'),
        greaterThan(border('choice-icon-bus')),
      );
      await press(tester, 'choice-color-teal');
      expect(
        find.descendant(
          of: find.byKey(const Key('choice-color-teal')),
          matching: find.byIcon(Icons.check_rounded),
        ),
        findsOneWidget,
      );
      expect(
        border('choice-color-teal'),
        greaterThan(border('choice-color-blue')),
      );
      await tester.pageBack();
      await tester.pumpAndSettle();
      await answer(tester, 'discard-confirm');
    }
  });
}
