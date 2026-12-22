// Three separate ways to start over, each asking first.
import 'package:carebridge/domain/board/board_library.dart';
import 'package:carebridge/domain/board/media_ref.dart';
import 'package:carebridge/domain/preferences/preferences.dart';
import 'package:carebridge/domain/vocabulary/ready_made_boards.dart';
import 'package:carebridge/services/board_library_store.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/board_harness.dart';
import '../../support/editor_harness.dart';
import '../../support/fake_board_library_store.dart';
import '../../support/fake_media_store.dart';
import '../../support/fake_preferences_store.dart';
import '../../support/fake_recent_choices_store.dart';
import '../../support/fake_settings_code_store.dart';
import '../../support/sample_boards.dart';
import '../../support/sdk_fonts.dart';
import '../../support/settings_harness.dart';

const _startOver = Key('start-over-list');
const _status = Key('start-over-status');
const _undoPreferences = Key('reset-preferences-undo');

/// Changed in every part, in a language of its own.
const _changed = Preferences(
  display: DisplayPreferences(highContrast: true),
  sound: SoundPreferences(pace: SpeechPace.slower, vibrates: false),
  touch: TouchPreferences(repeatPause: RepeatPause.two),
  menuLanguage: MenuLanguage.english,
);
const _standard = Preferences(menuLanguage: MenuLanguage.english);

final _boards = BoardLibrary(
  activeId: 'board-1',
  boards: [
    boardOf([englishChoice('swing'), englishChoice('bus')], name: 'Home'),
    boardOf([englishChoice('rest')], id: 'board-2', name: 'School'),
  ],
);

void main() {
  setUpAll(loadSdkFonts);

  late FakeBoardLibraryStore boards;
  late FakePreferencesStore preferences;
  late FakeSettingsCodeStore code;
  late FakeMediaStore media;
  late FakeRecentChoicesStore recent;

  setUp(() {
    boards = FakeBoardLibraryStore(_boards);
    preferences = FakePreferencesStore(_changed);
    code = FakeSettingsCodeStore();
    media = FakeMediaStore([(MediaKind.photo, samplePhotoBytes)]);
    recent = FakeRecentChoicesStore({
      'board-1': ['bus'],
    });
  });

  Future<void> openStartOver(WidgetTester tester) async {
    await pumpCareBridge(
      tester,
      boardStore: boards,
      store: preferences,
      codeStore: code,
      media: media,
      recentStore: recent,
    );
    await openFromSettings(tester, const Key('settings-start-over'));
  }

  /// Presses the button of one way to start over, and then yes.
  Future<void> startOver(WidgetTester tester, String way) async {
    await tapIn(tester, _startOver, Key(way));
    await answer(
      tester,
      Key(way == 'erase-everything' ? 'erase-confirm' : '$way-confirm'),
    );
  }

  testWidgets('each way asks first, the safe answer first, and changes '
      'nothing without a yes', (tester) async {
    await openStartOver(tester);
    for (final (way, question) in [
      ('reset-boards', 'reset-boards'),
      ('reset-preferences', 'reset-preferences'),
      ('erase-everything', 'erase'),
    ]) {
      await tapIn(tester, _startOver, Key(way));
      expect(find.byKey(Key('$question-confirmation')), findsOneWidget);
      expect(
        tester.getCenter(find.byKey(Key('$question-cancel'))).dy,
        lessThan(tester.getCenter(find.byKey(Key('$question-confirm'))).dy),
        reason: way,
      );
      await answer(tester, Key('$question-cancel'));
      expect(find.byKey(_status), findsNothing);
    }
    expect(boards.saved, _boards);
    expect(boards.saveCount, 0);
    expect(preferences.saved, _changed);
    expect(preferences.saveCount, 0);
    expect(media.files, isNotEmpty);
  });

  group('the original choices', () {
    testWidgets('replace the boards the question names, and nothing else', (
      tester,
    ) async {
      await openStartOver(tester);
      await tapIn(tester, _startOver, const Key('reset-boards'));
      expect(
        find.textContaining('Home (2 choices), School (1 choice)'),
        findsOneWidget,
      );
      await answer(tester, const Key('reset-boards-confirm'));
      expect(boards.saved, ReadyMadeBoards.originalLibrary());
      expect(preferences.saved, _changed);
      expect(find.byKey(_status), findsOneWidget);
      // They can be found under earlier versions too.
      expect(boards.kept.single.library, _boards);
      expect(boards.kept.single.reason, VersionReason.reset);

      await tapIn(tester, _startOver, const Key('start-over-back-to-board'));
      expect(boardOrder(tester), hasLength(6));
    });

    testWidgets('can be undone', (tester) async {
      await openStartOver(tester);
      await startOver(tester, 'reset-boards');
      await tester.tap(find.byKey(const Key('edit-undo')));
      await tester.pumpAndSettle();
      expect(boards.saved, _boards);
      await tapIn(tester, _startOver, const Key('start-over-back-to-board'));
      expect(boardOrder(tester), ['swing', 'bus']);
    });

    testWidgets('that cannot be saved leave the boards as they are', (
      tester,
    ) async {
      await openStartOver(tester);
      boards.saveError = StateError('disk full');
      await startOver(tester, 'reset-boards');
      expect(statusOf(tester, _status), contains('could not be saved'));
      expect(careBridge(tester).library.library, _boards);
    });
  });

  group('standard look, sound, and touch', () {
    testWidgets('leave the boards and the settings language alone, and show '
        'at once', (tester) async {
      await openStartOver(tester);
      await startOver(tester, 'reset-preferences');
      expect(preferences.saved, _standard);
      expect(boards.saveCount, 0);
      expect(
        statusOf(tester, _status),
        'Look, sound, and touch are back to standard.',
      );
      await tapIn(tester, _startOver, const Key('start-over-back-to-board'));
      expect(paletteOnBoard(tester).isHighContrast, isFalse);
      expect(boardOrder(tester), ['swing', 'bus']);
    });

    testWidgets('can be undone, also after asking for them twice', (
      tester,
    ) async {
      await openStartOver(tester);
      await startOver(tester, 'reset-preferences');
      await startOver(tester, 'reset-preferences');
      await tester.tap(find.byKey(_undoPreferences));
      await tester.pumpAndSettle();
      expect(preferences.saved, _changed);
      expect(
        statusOf(tester, _status),
        'Look, sound, and touch are as they were before.',
      );
      expect(find.byKey(_undoPreferences), findsNothing);
    });

    testWidgets('that cannot be saved change nothing', (tester) async {
      await openStartOver(tester);
      preferences.saveError = StateError('disk full');
      await startOver(tester, 'reset-preferences');
      expect(statusOf(tester, _status), contains('could not be saved'));
      expect(careBridge(tester).preferences.preferences, _changed);
      expect(find.byKey(_undoPreferences), findsNothing);
    });
  });

  testWidgets('undo always belongs to what was done last', (tester) async {
    await openStartOver(tester);
    await startOver(tester, 'reset-preferences');
    await startOver(tester, 'reset-boards');
    expect(find.byKey(_undoPreferences), findsNothing);
    await tester.tap(find.byKey(const Key('edit-undo')));
    await tester.pumpAndSettle();
    expect(boards.saved, _boards);
    expect(preferences.saved, _standard);
  });

  group('erasing everything', () {
    testWidgets('repeats what is lost, then shows the board as on the first '
        'day', (tester) async {
      await openStartOver(tester);
      await tapIn(tester, _startOver, const Key('erase-everything'));
      expect(
        find.textContaining(
          'This cannot be undone. Lost for good: Home (2 choices), School '
          '(1 choice)',
        ),
        findsOneWidget,
      );
      await answer(tester, const Key('erase-confirm'));

      expect(find.byKey(const Key('communication-grid')), findsOneWidget);
      expect(boardOrder(tester), hasLength(6));
      expect(paletteOnBoard(tester).isHighContrast, isFalse);
      expect(boards.savedText, isNull);
      expect(boards.kept, isEmpty);
      expect(preferences.saved, isNull);
      expect(media.files, isEmpty);
      expect(recent.saved, isEmpty);
      expect(careBridge(tester).library.canUndo, isFalse);
    });

    testWidgets('removes the code, so settings open without one', (
      tester,
    ) async {
      code = FakeSettingsCodeStore('1234');
      await pumpCareBridge(tester, codeStore: code);
      await holdSettingsButton(tester);
      for (final digit in ['1', '2', '3', '4']) {
        await tester.tap(find.byKey(Key('code-key-$digit')));
        await tester.pump();
      }
      await tester.pumpAndSettle();
      await tapIn(tester, settingsList, const Key('settings-start-over'));
      await startOver(tester, 'erase-everything');
      expect(code.saved, isNull);
      await holdSettingsButton(tester);
      expect(find.byKey(settingsList), findsOneWidget);
    });

    testWidgets('says so when something is left, and offers nothing back of '
        'what is gone', (tester) async {
      await openStartOver(tester);
      await startOver(tester, 'reset-preferences');
      boards.eraseError = StateError('locked');
      await startOver(tester, 'erase-everything');
      expect(
        statusOf(tester, _status),
        contains('Something is still on this device.'),
      );
      expect(preferences.saved, isNull);
      expect(find.byKey(_undoPreferences), findsNothing);
      await startOver(tester, 'reset-preferences');
      expect(find.byKey(_undoPreferences), findsNothing);

      boards.eraseError = null;
      await startOver(tester, 'erase-everything');
      expect(find.byKey(const Key('communication-grid')), findsOneWidget);
      expect(boards.savedText, isNull);
    });
  });

  testWidgets('works with a keyboard alone', (tester) async {
    await openStartOver(tester);
    for (final key in ['reset-boards', 'reset-boards-confirm', 'edit-undo']) {
      await tabTo(tester, Key(key));
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(
        boards.saved,
        key == 'reset-boards-confirm'
            ? ReadyMadeBoards.originalLibrary()
            : _boards,
      );
    }
  });

  for (final (name, size, textScale, language) in settingsPageSizes) {
    testWidgets('the page and its questions fit $name', (tester) async {
      preferences = FakePreferencesStore(
        language.copyWith(display: _changed.display),
      );
      await pumpCareBridge(
        tester,
        size: size,
        textScale: textScale,
        boardStore: boards,
        store: preferences,
      );
      await openFromSettings(tester, const Key('settings-start-over'));
      await expectPageFits(tester, _startOver);
      for (final way in ['reset-boards', 'reset-preferences']) {
        await tapIn(tester, _startOver, Key(way));
        expectWholeWords(tester);
        await answer(tester, Key('$way-confirm'));
        await expectPageFits(tester, _startOver);
      }
      await tapIn(tester, _startOver, const Key('erase-everything'));
      expectWholeWords(tester);
      await answer(tester, const Key('erase-confirm'));
      expect(boards.savedText, isNull);
    });
  }
}
