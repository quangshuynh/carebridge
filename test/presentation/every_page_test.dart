// Walks through every page a caregiver can open from settings, as a caregiver
// would. The pages have tests of their own for phones and tablets. This one
// looks at all of them in windows on a large screen, and in every look.
import 'package:carebridge/domain/board/board_language.dart';
import 'package:carebridge/domain/board/vietnamese_self.dart';
import 'package:carebridge/domain/preferences/preferences.dart';
import 'package:carebridge/domain/vocabulary/ready_made_boards.dart';
import 'package:carebridge/presentation/widgets/caregiver_widgets.dart';
import 'package:carebridge/services/board_library_store.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/board_harness.dart';
import '../support/contrast.dart';
import '../support/editor_harness.dart';
import '../support/fake_backup_files.dart';
import '../support/fake_board_library_store.dart';
import '../support/fake_media_store.dart';
import '../support/fake_photo_source.dart';
import '../support/fake_preferences_store.dart';
import '../support/fake_settings_code_store.dart';
import '../support/fake_voice_recorder.dart';
import '../support/focus_rings.dart';
import '../support/sdk_fonts.dart';
import '../support/settings_harness.dart';

/// Every page by the name of its list, with what to press to get there from
/// the first page of settings. A name may be only the start of a key.
const _pages = <String, List<String>>{
  'settings-list': [],
  'look-list': ['settings-look'],
  'touch-list': ['settings-touch'],
  'sound-list': ['settings-sound'],
  'languages-list': ['settings-languages'],
  'voice-list': ['settings-languages', 'languages-voice-en'],
  'choices-editor-list': ['settings-edit-choices'],
  'favorites-list': ['settings-edit-choices', 'choices-favorites'],
  'ready-list': ['settings-edit-choices', 'choices-add-ready'],
  'choice-detail-list': ['settings-edit-choices', 'choices-row-food'],
  'choice-form-list': [
    'settings-edit-choices',
    'choices-row-food',
    'choice-edit',
  ],
  'place-list': [
    'settings-edit-choices',
    'choices-row-food',
    'choice-move-place',
  ],
  'layout-list': ['settings-layout'],
  'boards-list': ['settings-boards'],
  'board-list': ['settings-boards', 'boards-row-'],
  'board-form-list': ['settings-boards', 'boards-row-', 'board-rename'],
  'versions-list': ['settings-versions'],
  'version-list': ['settings-versions', 'versions-row-'],
  'settings-code-list': ['settings-code'],
  'start-over-list': ['settings-start-over'],
};

/// Opens the page called [name] from the board, looks at it with [check], and
/// goes on to the next, until all have been seen.
Future<void> _visitEveryPage(
  WidgetTester tester, {
  required Preferences preferences,
  required Size size,
  required Future<void> Function(String name) check,
}) async {
  final board = ReadyMadeBoards.build(
    ReadyMadeBoard.everyday,
    name: 'At home',
    languages: const BoardLanguages(
      shown: [BoardLanguage.vietnamese, BoardLanguage.english],
      spoken: [BoardLanguage.vietnamese, BoardLanguage.english],
    ),
    self: VietnameseSelf.con,
  );
  final library = ReadyMadeBoards.originalLibrary().withAdded(board);
  final boards = FakeBoardLibraryStore(
    library.withActive(library.boards.last.id),
  );
  await boards.keepVersion(
    ReadyMadeBoards.originalLibrary(),
    reason: VersionReason.changes,
    at: DateTime(2026, 12, 22, 9, 30),
  );
  await pumpCareBridge(
    tester,
    size: size,
    store: FakePreferencesStore(preferences),
    boardStore: boards,
    media: FakeMediaStore(),
    photos: FakePhotoSource(),
    recorder: FakeVoiceRecorder(),
    backupFiles: FakeBackupFiles(),
  );
  await holdSettingsButton(tester);
  for (final MapEntry(key: name, value: path) in _pages.entries) {
    for (final control in path) {
      await _press(tester, control);
    }
    expect(_list(tester), Key(name));
    await check(name);
    for (final _ in path) {
      await goBack(tester);
    }
  }
}

/// The list of the page on screen.
Key _list(WidgetTester tester) =>
    tester.widget<CaregiverScaffold>(find.byType(CaregiverScaffold)).listKey!;

/// Presses the first control whose key starts with [name].
Future<void> _press(WidgetTester tester, String name) async {
  final list = _list(tester);
  final control = find.descendant(
    of: find.byKey(list),
    matching: find.byWidgetPredicate(
      (widget) => switch (widget.key) {
        ValueKey(:final String value) => value.startsWith(name),
        _ => false,
      },
      skipOffstage: false,
    ),
    skipOffstage: false,
  );
  expect(control, findsWidgets, reason: '$list has $name');
  await tapIn(tester, list, control.evaluate().first.widget.key!);
}

/// Everything on the page on screen that a keyboard should come to.
Set<FocusNode> _controls() => {
  for (final node in FocusManager.instance.rootScope.traversalDescendants)
    if (node is! FocusScopeNode &&
        (ModalRoute.of(node.context!)?.isCurrent ?? false))
      node,
};

/// Looks at the page on screen with [look] in a window as high as the page.
/// Of text at the edge of a window there may be too little to measure.
Future<void> _seeWhole(
  WidgetTester tester,
  Future<void> Function() look,
) async {
  final size = tester.view.physicalSize;
  // How high a long list is only shows on the way down.
  for (
    var more = positionOf(tester, _list(tester)).maxScrollExtent;
    more > 0;
    more = positionOf(tester, _list(tester)).maxScrollExtent
  ) {
    tester.view.physicalSize += Offset(0, more);
    await tester.pumpAndSettle();
  }
  await look();
  tester.view.physicalSize = size;
  await tester.pumpAndSettle();
}

/// Checks that everything on screen stands out from what it is on, and that
/// what can be pressed has a name and enough room for a finger.
Future<void> _expectReadable(
  WidgetTester tester,
  String page,
  DisplayPreferences display,
) async {
  await expectContrast(
    tester,
    text: display.highContrast ? 7 : 4.5,
    icon: display.highContrast ? 4.5 : 3,
    where: page,
  );
  for (final guideline in [
    labeledTapTargetGuideline,
    androidTapTargetGuideline,
  ]) {
    await expectLater(tester, meetsGuideline(guideline), reason: page);
  }
}

/// Goes through everything on screen with a keyboard.
Future<void> _expectKeyboardReach(WidgetTester tester, String page) async {
  final reached = <FocusNode>{};
  while (await pressTab(tester)) {
    final focus = FocusManager.instance.primaryFocus!;
    if (!reached.add(focus)) break;
    final isTyping =
        focus.context!.findAncestorWidgetOfExactType<EditableText>() != null;
    // A field shows it with its own border and the cursor.
    if (!isTyping) expectWholeRing(tester, '$page, ${reached.length}');
  }
  expect(reached, hasLength(greaterThan(1)), reason: page);
  expect(_controls().difference(reached), isEmpty, reason: page);
}

const _windows = [
  ('a desktop window', Size(1440, 900)),
  ('a low, wide desktop window', Size(1280, 480)),
];

const _looks = [
  ('the standard look', DisplayPreferences()),
  ('high contrast', DisplayPreferences(highContrast: true)),
  ('a dark look', DisplayPreferences(darkBackground: true)),
  (
    'a dark look with high contrast',
    DisplayPreferences(darkBackground: true, highContrast: true),
  ),
];

void main() {
  setUpAll(loadSdkFonts);

  for (final (name, size) in _windows) {
    for (final language in [MenuLanguage.english, MenuLanguage.vietnamese]) {
      testWidgets('every page of settings fits $name, in ${language.name}', (
        tester,
      ) async {
        await _visitEveryPage(
          tester,
          size: size,
          preferences: Preferences(menuLanguage: language),
          check: (name) async {
            await expectPageFits(tester, Key(name));
            if (language == MenuLanguage.vietnamese) {
              final first = ReadyMadeBoards.originalLibrary().active.name;
              expect(find.textContaining(first), findsNothing, reason: name);
            }
            // Lines stay short enough to read, and controls near each other.
            final list = tester.getRect(find.byKey(Key(name)));
            expect(list.center.dx, moreOrLessEquals(size.width / 2));
            for (final button in find.byType(CaregiverLink).evaluate()) {
              expect(button.size!.width, lessThanOrEqualTo(720), reason: name);
            }
          },
        );
      });
    }
  }

  testWidgets('a keyboard or switch reaches everything on every page, and '
      'shows where it is', (tester) async {
    await _visitEveryPage(
      tester,
      size: const Size(390, 844),
      preferences: const Preferences(menuLanguage: MenuLanguage.english),
      check: (name) => _expectKeyboardReach(tester, name),
    );
  });

  for (final (name, display) in _looks) {
    testWidgets('every page of settings can be read and used in $name', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await _visitEveryPage(
        tester,
        size: const Size(390, 844),
        preferences: Preferences(display: display),
        check: (name) =>
            _seeWhole(tester, () => _expectReadable(tester, name, display)),
      );
      semantics.dispose();
    });
  }

  group('the pages that ask for the settings code', () {
    Future<void> visit(
      WidgetTester tester, {
      required Preferences preferences,
      required Future<void> Function(String page) check,
      Size size = const Size(390, 844),
    }) async {
      await tester.pumpWidget(const SizedBox());
      await pumpCareBridge(
        tester,
        size: size,
        store: FakePreferencesStore(preferences),
        codeStore: FakeSettingsCodeStore('1234'),
      );
      await holdSettingsButton(tester);
      expect(find.byKey(const Key('code-dots')), findsOneWidget);
      await check('the code');
      await tester.tap(find.byKey(const Key('code-forgotten')));
      await tester.pumpAndSettle();
      expect(_list(tester), const Key('code-forgotten-list'));
      await check('without the code');
    }

    testWidgets('fit large windows', (tester) async {
      for (final (_, size) in _windows) {
        for (final language in [
          MenuLanguage.english,
          MenuLanguage.vietnamese,
        ]) {
          await visit(
            tester,
            size: size,
            preferences: Preferences(menuLanguage: language),
            check: (_) async => expectWholeWords(tester),
          );
        }
      }
    });

    testWidgets('can be read and used in every look', (tester) async {
      final semantics = tester.ensureSemantics();
      for (final (name, display) in _looks) {
        await visit(
          tester,
          preferences: Preferences(display: display),
          check: (page) => _expectReadable(tester, '$page in $name', display),
        );
      }
      semantics.dispose();
    });

    testWidgets('can be used with a keyboard or switch', (tester) async {
      await visit(
        tester,
        preferences: const Preferences(),
        check: (page) => _expectKeyboardReach(tester, page),
      );
    });
  });
}
