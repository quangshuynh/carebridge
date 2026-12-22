// The picture of a choice: a drawn one, an emoji or a letter, or none.
import 'package:carebridge/domain/board/board_choice.dart';
import 'package:carebridge/domain/choice_visual_catalog.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/editor_harness.dart';
import '../../support/sample_boards.dart';
import '../../support/sdk_fonts.dart';
import 'form_harness.dart';

void main() {
  setUpAll(loadSdkFonts);

  late FormDevice device;
  setUp(() => device = FormDevice());

  Future<void> openWithWords(WidgetTester tester) async {
    await device.start(tester);
    await openForm(tester);
    await typeWords(tester);
  }

  testWidgets('a new choice begins with the drawn pictures, and with none '
      'picked', (tester) async {
    await openWithWords(tester);
    expect(await previewedPicture(tester), isNull);
    await show(tester, find.byKey(const Key('choice-icon-food')));
    expect(find.byKey(const Key('choice-icon-error')), findsNothing);

    await press(tester, 'choice-save');
    expect(isFormOpen(), isTrue);
    expect(device.boards.saveCount, 0);
    expect(
      status(tester)!.message,
      'Some details need attention. See the messages above.',
    );
    await show(tester, find.byKey(const Key('choice-icon-error')));
    expect(
      find.text('Choose a picture, or “No picture”.').hitTestable(),
      findsOneWidget,
    );

    await press(tester, 'choice-icon-swim');
    expect(status(tester), isNull);
    expect(await previewedPicture(tester), const IconPicture('swim'));
    expect(find.byKey(const Key('choice-icon-error')), findsNothing);
    await press(tester, 'choice-save');
    expect(device.saved('custom-1').picture, const IconPicture('swim'));
  });

  testWidgets('every kind but “No picture” needs one to be picked', (
    tester,
  ) async {
    await openWithWords(tester);
    for (final kind in ['photo', 'symbol']) {
      await press(tester, 'picture-kind-$kind');
      expect(await previewedPicture(tester), isNull, reason: kind);
      await press(tester, 'choice-save');
      expect(status(tester)!.isProblem, isTrue, reason: kind);
      await show(tester, find.byKey(const Key('choice-icon-error')));
    }
    expect(device.boards.saveCount, 0);

    await press(tester, 'picture-kind-none');
    expect(status(tester), isNull);
    expect(find.byKey(const Key('choice-icon-error')), findsNothing);
    expect(
      find.text('The button shows only the words, and shows them larger.'),
      findsOneWidget,
    );
    expect(await previewedPicture(tester), const NoPicture());
    await press(tester, 'choice-save');
    expect(device.saved('custom-1').picture, const NoPicture());
  });

  testWidgets('what was picked for one kind is remembered while another is '
      'tried', (tester) async {
    await openWithWords(tester);
    await press(tester, 'choice-icon-swim');
    await press(tester, 'picture-kind-photo');
    await press(tester, 'photo-choose');
    await press(tester, 'photo-whole');
    await press(tester, 'picture-kind-symbol');
    await type(tester, 'picture-symbol-field', '🏊');
    await press(tester, 'picture-kind-none');

    for (final (kind, picture) in [
      ('drawn', const IconPicture('swim')),
      ('photo', PhotoPicture(samplePhoto, showsWhole: true)),
      ('symbol', const SymbolPicture('🏊')),
      ('none', const NoPicture()),
    ]) {
      await press(tester, 'picture-kind-$kind');
      expect(await previewedPicture(tester), picture, reason: kind);
    }
    await press(tester, 'picture-kind-symbol');
    await press(tester, 'choice-save');
    expect(device.saved('custom-1').picture, const SymbolPicture('🏊'));
  });

  testWidgets('a choice opens with the kind of picture it has', (tester) async {
    const pictures = {
      'drawn': IconPicture('swim'),
      'symbol': SymbolPicture('A'),
      'none': NoPicture(),
    };
    device = FormDevice(
      libraryOf([
        for (final MapEntry(key: id, value: picture) in pictures.entries)
          englishChoice(id, picture: picture),
        englishChoice('photo', picture: PhotoPicture(samplePhoto)),
      ]),
    );
    await device.start(tester);
    for (final kind in ['drawn', 'symbol', 'none', 'photo']) {
      await openForm(tester, editing: kind);
      expect(
        await previewedPicture(tester),
        device.saved(kind).picture,
        reason: kind,
      );
      final option = find.byKey(Key('picture-kind-$kind'));
      await show(tester, option);
      expect(
        find.descendant(
          of: option,
          matching: find.byIcon(Icons.radio_button_checked_rounded),
        ),
        findsOneWidget,
        reason: kind,
      );
      await press(tester, 'choice-cancel');
      expect(isFormOpen(), isFalse, reason: 'nothing was changed');
    }
  });

  group('one emoji or one letter', () {
    String typed(WidgetTester tester) => tester
        .widget<TextField>(find.byKey(const Key('picture-symbol-field')))
        .controller!
        .text;

    testWidgets('is all the field accepts, and another one replaces it', (
      tester,
    ) async {
      await openWithWords(tester);
      await press(tester, 'picture-kind-symbol');
      expect(
        find.text('For example 🙂 or A. Another one replaces it.'),
        findsOneWidget,
      );
      for (final (entered, kept) in [
        ('A', 'A'),
        ('AB', 'B'),
        ('Ơi', 'i'),
        // Several characters to a computer, but one to a person.
        ('👨‍👩‍👧', '👨‍👩‍👧'),
        ('👨‍👩‍👧🇻🇳', '🇻🇳'),
        (' ', ''),
        ('\n', ''),
        ('C ', 'C'),
      ]) {
        await type(tester, 'picture-symbol-field', entered);
        expect(typed(tester), kept, reason: entered);
      }
      expect(await previewedPicture(tester), const SymbolPicture('C'));
      await press(tester, 'choice-save');
      expect(device.saved('custom-1').picture, const SymbolPicture('C'));
    });

    testWidgets('typed before the one that is there replaces it as well', (
      tester,
    ) async {
      await openWithWords(tester);
      await press(tester, 'picture-kind-symbol');
      await type(tester, 'picture-symbol-field', 'A');
      tester.testTextInput.updateEditingValue(
        const TextEditingValue(
          text: 'BA',
          selection: TextSelection.collapsed(offset: 1),
        ),
      );
      await tester.pumpAndSettle();
      expect(typed(tester), 'B');
    });
  });

  group('drawn pictures', () {
    Finder heading(String name) => inList(
      formList,
      find.descendant(
        of: find.byWidgetPredicate(
          (widget) =>
              widget is Semantics && (widget.properties.header ?? false),
        ),
        matching: find.text(name),
      ),
    );

    testWidgets('are in groups, with a button that goes to each', (
      tester,
    ) async {
      await openWithWords(tester);
      final top = tester.getTopLeft(find.byKey(formList)).dy;
      for (final (group, name) in [
        (PictureGroup.outside, 'Outside'),
        (PictureGroup.food, 'Food'),
        (PictureGroup.people, 'People'),
      ]) {
        await press(tester, 'picture-group-${group.name}');
        expect(
          tester.getTopLeft(heading(name)).dy - top,
          inInclusiveRange(0, 40),
          reason: name,
        );
        final first = ChoiceVisualCatalog.iconGroups[group]!.first;
        expect(
          find.byKey(Key('choice-icon-$first')).hitTestable(),
          findsOneWidget,
        );
      }
    });

    testWidgets('are all there, each under its group', (tester) async {
      await openWithWords(tester);
      await show(tester, heading('Food'));
      final headings = [
        for (final name in [
          'Food',
          'Home',
          'Outside',
          'Play',
          'People',
          'Signs',
        ])
          tester.getTopLeft(heading(name)).dy,
        double.infinity,
      ];
      expect(headings, [...headings]..sort());
      for (final (index, ids)
          in ChoiceVisualCatalog.iconGroups.values.indexed) {
        for (final id in ids) {
          expect(
            tester.getTopLeft(find.byKey(Key('choice-icon-$id'))).dy,
            inExclusiveRange(headings[index], headings[index + 1]),
            reason: id,
          );
        }
      }
    });

    testWidgets('are found with a keyboard: it goes on from the first of the '
        'group', (tester) async {
      await openWithWords(tester);
      await show(tester, find.byKey(const Key('picture-group-play')));
      final button = find.descendant(
        of: find.byKey(const Key('picture-group-play')),
        matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
      );
      Focus.of(
        tester.element(
          find.descendant(of: button, matching: find.byType(Text)),
        ),
      ).requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      final first = ChoiceVisualCatalog.iconGroups[PictureGroup.play]!.first;
      expect(await previewedPicture(tester), IconPicture(first));
    });

    testWidgets('are found with a screen reader: it goes on from the name of '
        'the group', (tester) async {
      final semantics = tester.ensureSemantics();
      final focused = <Object?>[];
      tester.binding.defaultBinaryMessenger.setMockDecodedMessageHandler(
        SystemChannels.accessibility,
        (message) async {
          if (message case {'type': 'focus', 'nodeId': final nodeId}) {
            focused.add(nodeId);
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger
            .setMockDecodedMessageHandler<Object?>(
              SystemChannels.accessibility,
              null,
            ),
      );
      await openWithWords(tester);
      await press(tester, 'picture-group-signs');
      final group = tester.getSemantics(heading('Signs'));
      expect(focused, [group.id]);
      expect(group, isSemantics(label: 'Signs', isHeader: true));
      semantics.dispose();
    });
  });
}
