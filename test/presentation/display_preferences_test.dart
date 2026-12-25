// How the caregiver's display preferences change cards and the message.
import 'dart:math' as math;

import 'package:carebridge/domain/board/board_choice.dart';
import 'package:carebridge/domain/board/board_language.dart';
import 'package:carebridge/domain/board/board_library.dart';
import 'package:carebridge/domain/board/media_ref.dart';
import 'package:carebridge/domain/board/vietnamese_self.dart';
import 'package:carebridge/domain/choice_visual_catalog.dart';
import 'package:carebridge/domain/preferences/preferences.dart';
import 'package:carebridge/domain/vocabulary/ready_made_boards.dart';
import 'package:carebridge/presentation/care_bridge_theme.dart';
import 'package:carebridge/presentation/widgets/fitted_text.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/board_harness.dart';
import '../support/contrast.dart';
import '../support/fake_board_library_store.dart';
import '../support/fake_media_store.dart';
import '../support/fake_preferences_store.dart';
import '../support/sample_boards.dart';
import '../support/sdk_fonts.dart';

Future<void> _pumpBoard(
  WidgetTester tester,
  DisplayPreferences display, {
  Size size = const Size(390, 844),
  double textScale = 1,
  FakeBoardLibraryStore? boards,
  FakeMediaStore? media,
}) => pumpCareBridge(
  tester,
  size: size,
  textScale: textScale,
  store: FakePreferencesStore(Preferences(display: display)),
  boardStore: boards,
  media: media,
);

Material _cardMaterial(WidgetTester tester, String id) =>
    tester.widget<Material>(
      find
          .ancestor(of: choiceFinder(id), matching: find.byType(Material))
          .first,
    );

RenderParagraph _paragraphOn(WidgetTester tester, String id) =>
    tester.renderObject<RenderParagraph>(
      find
          .descendant(of: choiceFinder(id), matching: find.byType(RichText))
          .last,
    );

double _labelSizeOn(WidgetTester tester, String id) =>
    _paragraphOn(tester, id).text.style!.fontSize!;

Finder _iconOn(String id) =>
    find.descendant(of: choiceFinder(id), matching: find.byType(Icon));

void main() {
  setUpAll(loadSdkFonts);

  group('contrast ratios', () {
    for (final (name, palette) in [
      ('light', CareBridgePalette.standard),
      ('light high contrast', CareBridgePalette.highContrast),
      ('dark', CareBridgePalette.dark),
      ('dark high contrast', CareBridgePalette.darkHighContrast),
    ]) {
      test('$name text and pictures stand out on every card and surface, '
          'and so does the ring of a keyboard', () {
        final cards = [
          palette.plainCard,
          for (final option in ChoiceVisualCatalog.colors)
            palette.colorfulCard.on(option.color),
        ];
        for (final card in cards) {
          for (final color in [card.ink, card.picture]) {
            expect(
              contrastBetween(color, card.background),
              greaterThanOrEqualTo(7),
            );
          }
          expect(
            contrastBetween(card.onPicture, card.picture),
            greaterThanOrEqualTo(7),
          );
        }
        for (final surface in [palette.background, palette.surface]) {
          expect(contrastBetween(palette.ink, surface), greaterThan(7));
          expect(contrastBetween(palette.outline, surface), greaterThan(7));
          expect(contrastBetween(palette.focus, surface), greaterThan(3));
        }
        expect(
          contrastBetween(palette.onSelectedSurface, palette.selectedSurface),
          greaterThan(7),
        );
      });
    }
  });

  testWidgets('a dark background keeps the colors of the choices and turns '
      'the device\'s own symbols light', (tester) async {
    await _pumpBoard(tester, const DisplayPreferences(darkBackground: true));
    final palette = paletteOnBoard(tester);
    expect(palette, CareBridgePalette.dark);
    expect(
      Theme.of(tester.element(choiceFinder('food'))).scaffoldBackgroundColor,
      palette.background,
    );
    expect(_cardMaterial(tester, 'help').color, const Color(0xFFFFC8C2));
    expect(
      _paragraphOn(tester, 'help').text.style!.color,
      palette.colorfulCard.ink,
    );
    final region = tester.widget<AnnotatedRegion<SystemUiOverlayStyle>>(
      find.byType(AnnotatedRegion<SystemUiOverlayStyle>).first,
    );
    expect(region.value, SystemUiOverlayStyle.light);

    await tester.tap(choiceFinder('help'));
    await tester.pump();
    final shape =
        _cardMaterial(tester, 'help').shape! as RoundedRectangleBorder;
    expect(shape.side.color, palette.outline);
    expect(shape.side.width, 6);
    expect(find.byKey(const Key('selected-check')), findsOneWidget);
  });

  testWidgets('without card colors every card is plain', (tester) async {
    for (final (display, palette) in [
      (const DisplayPreferences(cardColors: false), CareBridgePalette.standard),
      (
        const DisplayPreferences(cardColors: false, darkBackground: true),
        CareBridgePalette.dark,
      ),
    ]) {
      await tester.pumpWidget(const SizedBox());
      await _pumpBoard(tester, display);
      for (final id in ['food', 'help', 'finished']) {
        expect(
          _cardMaterial(tester, id).color,
          palette.plainCard.background,
          reason: id,
        );
        expect(
          _paragraphOn(tester, id).text.style!.color,
          palette.plainCard.ink,
        );
      }
    }
  });

  testWidgets('pictures alone show no words on the cards, which screen '
      'readers still read, and never leave a card blank', (tester) async {
    final semantics = tester.ensureSemantics();
    await _pumpBoard(
      tester,
      const DisplayPreferences(cardContent: CardContent.pictures),
      boards: FakeBoardLibraryStore(
        libraryOf([
          englishChoice('food', label: 'Food'),
          englishChoice('plain', label: 'No drawing', picture: NoPicture()),
        ]),
      ),
    );
    expect(find.text('Food'), findsNothing);
    expect(_iconOn('food'), findsOneWidget);
    expect(find.bySemanticsLabel('Food'), findsOneWidget);
    expect(find.text('No drawing'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('words alone show no pictures, and the message still shows '
      'both', (tester) async {
    await _pumpBoard(
      tester,
      const DisplayPreferences(cardContent: CardContent.words),
    );
    expect(find.text('Food'), findsOneWidget);
    expect(_iconOn('food'), findsNothing);
    await tester.tap(choiceFinder('food'));
    await tester.pump();
    expect(
      find.descendant(
        of: find.byKey(const Key('confirmation-visual')),
        matching: find.byType(Icon),
      ),
      findsOneWidget,
    );
  });

  testWidgets('no mark covers a letter of words shown without a picture', (
    tester,
  ) async {
    Rect? markOn(String id, String mark) {
      final found = find.descendant(
        of: choiceFinder(id),
        matching: find.byKey(Key(mark)),
      );
      if (found.evaluate().isEmpty) return null;
      // The check is an icon on a round mark that is larger than it.
      return tester.widget(found) is Icon
          ? tester.getRect(
              find.ancestor(of: found, matching: find.byType(Container)).first,
            )
          : tester.getRect(found);
    }

    final board = ReadyMadeBoards.build(
      ReadyMadeBoard.everyday,
      name: 'Home',
      languages: const BoardLanguages(
        shown: [BoardLanguage.vietnamese, BoardLanguage.english],
        spoken: [BoardLanguage.vietnamese],
      ),
      self: VietnameseSelf.con,
    );
    for (final size in const [
      Size(320, 568),
      Size(360, 740),
      Size(390, 844),
      Size(844, 390),
      Size(820, 1180),
    ]) {
      await _pumpBoard(
        tester,
        const DisplayPreferences(cardContent: CardContent.words),
        size: size,
        boards: FakeBoardLibraryStore(
          BoardLibrary(boards: [board], activeId: board.id),
        ),
      );
      Map<String, Rect> words() => {
        for (final choice in [...board.choices, ...board.quickAnswers])
          if (choiceFinder(choice.id).evaluate().isNotEmpty)
            choice.id: tester.getRect(
              find.descendant(
                of: choiceFinder(choice.id),
                matching: find.byType(FittedLines),
              ),
            ),
      };
      final before = words();
      var marks = 0;
      for (final MapEntry(key: id, value: rect) in before.entries) {
        final choice = board.byId(id)!;
        if (!choice.opensFolder) {
          boardController(tester).activate(choice);
          await tester.pump();
          expect(words(), before, reason: 'choosing moves no words');
        }
        for (final mark in ['folder-mark', 'selected-check']) {
          final covered = markOn(id, mark);
          if (covered == null) continue;
          marks++;
          expect(
            covered.overlaps(rect.deflate(0.01)),
            isFalse,
            reason: '$size: $mark on $id at $covered, words at $rect',
          );
        }
      }
      expect(marks, greaterThanOrEqualTo(before.length));
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('the check mark stands apart from a picture that reaches under '
      'it', (tester) async {
    // On the small cards of a phone the picture and the mark, both dark,
    // would run into each other.
    final board = ReadyMadeBoards.build(
      ReadyMadeBoard.everyday,
      name: 'Home',
      languages: BoardLanguages.english,
      self: VietnameseSelf.omitted,
    );
    for (final display in const [
      DisplayPreferences(),
      DisplayPreferences(darkBackground: true),
      DisplayPreferences(highContrast: true),
      DisplayPreferences(darkBackground: true, highContrast: true),
    ]) {
      await _pumpBoard(
        tester,
        display,
        boards: FakeBoardLibraryStore(
          BoardLibrary(boards: [board], activeId: board.id),
        ),
      );
      for (final choice in board.quickAnswers) {
        boardController(tester).activate(choice);
        await tester.pumpAndSettle();
        final mark = find
            .ancestor(
              of: find.byKey(const Key('selected-check')),
              matching: find.byType(Container),
            )
            .first;
        final area = tester.getRect(mark);
        final color =
            (tester.widget<Container>(mark).decoration! as BoxDecoration)
                .color!;
        final (pixels, width) = await pixelsOnScreen(tester);
        double contrastAt(Offset place) => contrastBetween(
          color,
          colorOfPixel(pixels[place.dy.floor() * width + place.dx.floor()]),
        );
        // The picture is somewhere between straight down and straight left.
        for (var turn = 0; turn <= 90; turn += 15) {
          final direction = Offset.fromDirection((90 + turn) * math.pi / 180);
          final edge = [
            for (var step = -2.0; step <= 2; step += 0.5)
              contrastAt(area.center + direction * (area.width / 2 + step)),
          ];
          expect(
            edge.reduce(math.max),
            greaterThanOrEqualTo(3),
            reason: '${choice.id} at $turn degrees with $display',
          );
        }
      }
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('larger words and larger or smaller pictures take effect', (
    tester,
  ) async {
    final labels = <double>[];
    for (final wordSize in WordSize.values) {
      await tester.pumpWidget(const SizedBox());
      await _pumpBoard(tester, DisplayPreferences(wordSize: wordSize));
      labels.add(_labelSizeOn(tester, 'food'));
    }
    expect(labels, orderedEquals(labels.toList()..sort()));
    expect(labels.toSet(), hasLength(3));

    final pictures = <double>[];
    for (final pictureSize in PictureSize.values) {
      await tester.pumpWidget(const SizedBox());
      await _pumpBoard(tester, DisplayPreferences(pictureSize: pictureSize));
      pictures.add(tester.getSize(_iconOn('food')).width);
    }
    expect(pictures, orderedEquals(pictures.toList()..sort()));
    expect(pictures.toSet(), hasLength(3));
  });

  testWidgets('a photograph follows the size of pictures', (tester) async {
    final widths = <double>[];
    for (final pictureSize in PictureSize.values) {
      await tester.pumpWidget(const SizedBox());
      await _pumpBoard(
        tester,
        DisplayPreferences(pictureSize: pictureSize),
        boards: FakeBoardLibraryStore(
          libraryOf([
            englishChoice(
              'mug',
              label: 'My mug',
              picture: PhotoPicture(samplePhoto),
            ),
            englishChoice('food', label: 'Food'),
          ]),
        ),
        media: FakeMediaStore([(MediaKind.photo, samplePhotoBytes)]),
      );
      widths.add(
        tester
            .getSize(
              find.descendant(
                of: choiceFinder('mug'),
                matching: find.byType(ClipRRect),
              ),
            )
            .width,
      );
    }
    expect(widths[0], lessThan(widths[1]));
    expect(widths[1], widths[2], reason: 'already as wide as its card allows');
  });

  testWidgets('reduced motion reaches every screen', (tester) async {
    await _pumpBoard(tester, const DisplayPreferences(reducesMotion: true));
    final board = tester.element(choiceFinder('food'));
    expect(MediaQuery.disableAnimationsOf(board), isTrue);
    expect(Theme.of(board).splashFactory, NoSplash.splashFactory);

    await tester.tap(choiceFinder('food'));
    await tester.pump();
    expect(
      tester
          .widget<AnimatedContainer>(
            find.byKey(const Key('confirmation-banner')),
          )
          .duration,
      Duration.zero,
    );
  });

  testWidgets('the device asking for less motion is enough', (tester) async {
    await pumpCareBridge(tester);
    bool isStill() {
      final board = tester.element(choiceFinder('food'));
      return MediaQuery.disableAnimationsOf(board) &&
          Theme.of(board).splashFactory == NoSplash.splashFactory;
    }

    expect(isStill(), isFalse);
    for (final (device, features) in const [
      ('Android', FakeAccessibilityFeatures(disableAnimations: true)),
      ('an iPhone', FakeAccessibilityFeatures(reduceMotion: true)),
    ]) {
      tester.platformDispatcher.accessibilityFeaturesTestValue = features;
      await tester.pump();
      expect(isStill(), isTrue, reason: device);
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures();
      await tester.pump();
      expect(isStill(), isFalse, reason: device);
    }
  });

  for (final size in [
    const Size(320, 568),
    const Size(390, 844),
    const Size(844, 390),
    const Size(1024, 768),
  ]) {
    for (final display in [
      const DisplayPreferences(
        wordSize: WordSize.largest,
        pictureSize: PictureSize.large,
      ),
      const DisplayPreferences(
        wordSize: WordSize.largest,
        cardContent: CardContent.words,
      ),
      const DisplayPreferences(cardContent: CardContent.pictures),
    ]) {
      testWidgets('${display.cardContent.id} with ${display.wordSize.id} words '
          'and 2x text keep every word whole at $size', (tester) async {
        await _pumpBoard(tester, display, size: size, textScale: 2);
        await tester.tap(choiceFinder('finished'));
        await tester.pump();
        expect(tester.takeException(), isNull);
        for (final id in ['food', 'drink', 'help', 'finished']) {
          final paragraphs = tester.renderObjectList<RenderParagraph>(
            find.descendant(
              of: choiceFinder(id),
              matching: find.byType(RichText),
            ),
          );
          for (final paragraph in paragraphs) {
            expect(paragraph.didExceedMaxLines, isFalse, reason: id);
          }
        }
      });
    }
  }
}
