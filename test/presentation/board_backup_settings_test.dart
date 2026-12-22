// Board backup in settings (issue #8): caregivers export and import from
// settings only, with a confirmation, clear feedback, and no change to the
// board's choices or speech.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:carebridge/domain/backup/backup.dart';
import 'package:carebridge/domain/backup/backup_format.dart';
import 'package:carebridge/domain/preferences/preferences.dart';
import 'package:carebridge/domain/vocabulary/ready_made_boards.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/board_harness.dart';
import '../support/editor_harness.dart';
import '../support/fake_backup_files.dart';
import '../support/fake_board_library_store.dart';
import '../support/fake_preferences_store.dart';
import '../support/fake_speech_service.dart';
import '../support/sample_boards.dart';
import '../support/sdk_fonts.dart';
import '../support/settings_harness.dart';

const _export = Key('backup-export');
const _import = Key('backup-import');
const _dialog = Key('import-confirmation');

Uint8List _backupOf({required bool highContrast}) => BackupFormat.encode(
  Backup(
    preferences: Preferences(
      display: DisplayPreferences(highContrast: highContrast),
    ),
    library: ReadyMadeBoards.originalLibrary(),
  ),
);

/// Scrolls settings until [key] is built and fully visible.
Future<void> _scrollTo(WidgetTester tester, Key key) =>
    reveal(tester, settingsList, find.byKey(key));

/// Scrolls to the high contrast switch and reads its state in words.
Future<String> _highContrastState(WidgetTester tester) async {
  const state = Key('high-contrast-state');
  await _scrollTo(tester, state);
  return tester.widget<Text>(find.byKey(state)).data!;
}

Future<void> _tapInSettings(WidgetTester tester, Key key) async {
  await _scrollTo(tester, key);
  await tester.tap(find.byKey(key));
  await tester.pumpAndSettle();
}

/// The confirmation dialog's own entrance animation.
Animation<double> _dialogAnimation(WidgetTester tester) =>
    ModalRoute.of(tester.element(find.byKey(_dialog)))!.animation!;

String _status(WidgetTester tester) => tester
    .widget<Semantics>(find.byKey(const Key('backup-status')))
    .properties
    .label!;

void main() {
  setUpAll(loadSdkFonts);

  late FakeBackupFiles files;
  late FakePreferencesStore store;
  late FakeSpeechService speech;

  setUp(() {
    files = FakeBackupFiles();
    store = FakePreferencesStore(const Preferences());
    speech = FakeSpeechService();
  });

  Future<void> openSettings(
    WidgetTester tester, {
    Size size = const Size(390, 844),
    double textScale = 1,
    bool disableAnimations = false,
  }) async {
    await pumpCareBridge(
      tester,
      size: size,
      textScale: textScale,
      speech: speech,
      store: store,
      backupFiles: files,
      disableAnimations: disableAnimations,
    );
    await holdSettingsButton(tester);
  }

  testWidgets('backup lives only in settings; the board is unchanged', (
    tester,
  ) async {
    await pumpCareBridge(tester, store: store, backupFiles: files);
    expect(find.byKey(_export), findsNothing);
    expect(find.byKey(_import), findsNothing);
    for (final choice in ReadyMadeBoards.originalChoices()) {
      expect(choiceFinder(choice.id), findsOneWidget);
    }
    await holdSettingsButton(tester);
    await _scrollTo(tester, _import);
    expect(find.byKey(_export), findsOneWidget);
    expect(find.byKey(_import), findsOneWidget);
  });

  group('export', () {
    testWidgets('saves the settings and confirms without changing them', (
      tester,
    ) async {
      store.saved = const Preferences(
        display: DisplayPreferences(highContrast: true),
      );
      await openSettings(tester);
      await _tapInSettings(tester, _export);

      expect(_status(tester), 'Backup saved. Your settings are unchanged.');
      final saved = BackupFormat.decode(files.savedFiles.single);
      expect(saved.preferences.display.highContrast, isTrue);
      expect(saved.library, ReadyMadeBoards.originalLibrary());
      expect(store.saveCount, 0);
      expect(find.byKey(_dialog), findsNothing);
    });

    testWidgets('cancellation and failure are each explained', (tester) async {
      await openSettings(tester);
      files.saveAccepted = false;
      await _tapInSettings(tester, _export);
      expect(_status(tester), 'Export cancelled. No file was saved.');

      files.saveError = const FileSystemException('No space left');
      await _tapInSettings(tester, _export);
      expect(_status(tester), contains('could not be saved'));
      expect(_status(tester), contains('Your settings are unchanged.'));
      expect(files.savedFiles, isEmpty);
    });

    testWidgets('repeated taps while saving start only one export and give '
        'no extra feedback', (tester) async {
      await openSettings(tester);
      files.pendingSave = Completer<void>();
      await _scrollTo(tester, _import);
      await tester.tap(find.byKey(_export));
      await tester.pump();
      await tester.tap(find.byKey(_export), warnIfMissed: false);
      await tester.tap(find.byKey(_import), warnIfMissed: false);
      await tester.pump();
      expect(find.byKey(const Key('backup-status')), findsNothing);

      files.pendingSave!.complete();
      await tester.pumpAndSettle();
      expect(files.saveCount, 1);
      expect(files.openCount, 0);
      expect(_status(tester), startsWith('Backup saved.'));
    });
  });

  group('import', () {
    testWidgets('shows what will change, then replaces settings once '
        'confirmed, and the board still communicates', (tester) async {
      files.fileToOpen = _backupOf(highContrast: true);
      await openSettings(tester);
      await _tapInSettings(tester, _import);

      expect(find.byKey(_dialog), findsOneWidget);
      expect(find.text('Replace boards and settings?'), findsOneWidget);
      expect(
        find.text('High contrast: Off now, On after import.'),
        findsOneWidget,
      );
      expect(
        store.saved,
        const Preferences(display: DisplayPreferences(highContrast: false)),
      );

      await tester.tap(find.byKey(const Key('import-confirm')));
      await tester.pumpAndSettle();

      expect(find.byKey(_dialog), findsNothing);
      expect(
        _status(tester),
        'Backup imported. Your settings and choices were replaced.',
      );
      expect(
        store.saved,
        const Preferences(display: DisplayPreferences(highContrast: true)),
      );
      expect(await _highContrastState(tester), 'On');

      await _scrollTo(tester, const Key('settings-done'));
      await returnToBoard(tester);
      expect(paletteOnBoard(tester).isHighContrast, isTrue);
      for (final choice in ReadyMadeBoards.originalChoices()) {
        expect(choiceFinder(choice.id), findsOneWidget);
      }
      await tester.tap(choiceFinder('help'));
      await tester.pump();
      expect(speech.spokenPhrases, ['I need help.']);
      expect(find.text('I need help.'), findsOneWidget);
    });

    testWidgets('keeping current settings changes nothing', (tester) async {
      files.fileToOpen = _backupOf(highContrast: true);
      await openSettings(tester);
      await _tapInSettings(tester, _import);
      await tester.tap(find.byKey(const Key('import-cancel')));
      await tester.pumpAndSettle();

      expect(_status(tester), 'Import cancelled. Nothing was changed.');
      expect(store.saveCount, 0);
      expect(await _highContrastState(tester), 'Off');
    });

    testWidgets('dismissing the confirmation changes nothing', (tester) async {
      files.fileToOpen = _backupOf(highContrast: true);
      await openSettings(tester);
      await _tapInSettings(tester, _import);
      await tester.tapAt(const Offset(4, 4));
      await tester.pumpAndSettle();

      expect(find.byKey(_dialog), findsNothing);
      expect(_status(tester), 'Import cancelled. Nothing was changed.');
      expect(store.saveCount, 0);
    });

    testWidgets('cancelling the file picker is explained', (tester) async {
      await openSettings(tester);
      await _tapInSettings(tester, _import);
      expect(find.byKey(_dialog), findsNothing);
      expect(_status(tester), 'Import cancelled. Nothing was changed.');
    });

    final rejected = <String, (List<int>, String)>{
      'a file that is not a backup': (
        utf8.encode('{"hello": "world"}'),
        'That file is not a CareBridge backup. Nothing was changed.',
      ),
      'a backup from a newer version': (
        utf8.encode(
          '{"format": "carebridge.board-backup", "schemaVersion": 4, '
          '"settings": {"highContrast": true}}',
        ),
        'That backup is from a newer version of CareBridge. Update '
            'CareBridge, then try again. Nothing was changed.',
      ),
      'a damaged backup': (
        utf8.encode(
          '{"format": "carebridge.board-backup", "schemaVersion": 1, '
          '"settings": {"highContrast": true, "photo": "/sdcard/a.png"}}',
        ),
        'That backup is damaged or has settings CareBridge does not '
            'support. Nothing was changed.',
      ),
      'an oversized file': (
        Uint8List(BackupFormat.maxBytes + 1),
        'That file is too large to be a CareBridge backup. '
            'Nothing was changed.',
      ),
    };
    rejected.forEach((name, testCase) {
      final (bytes, message) = testCase;
      testWidgets('$name is rejected without asking or changing anything', (
        tester,
      ) async {
        files.fileToOpen = Uint8List.fromList(bytes);
        await openSettings(tester);
        await _tapInSettings(tester, _import);
        expect(find.byKey(_dialog), findsNothing);
        expect(_status(tester), message);
        expect(store.saveCount, 0);
        expect(await _highContrastState(tester), 'Off');
      });
    });

    testWidgets('an unreadable file is explained', (tester) async {
      files.openError = const FileSystemException('Permission denied');
      await openSettings(tester);
      await _tapInSettings(tester, _import);
      expect(
        _status(tester),
        'That file could not be opened. Nothing was changed.',
      );
    });

    testWidgets('a save failure keeps the previous settings on screen and in '
        'storage', (tester) async {
      files.fileToOpen = _backupOf(highContrast: true);
      await openSettings(tester);
      await _tapInSettings(tester, _import);
      store.saveError = StateError('disk full');
      await tester.tap(find.byKey(const Key('import-confirm')));
      await tester.pumpAndSettle();

      expect(
        _status(tester),
        'What is in the backup could not be saved on this device. '
        'Nothing was changed. Try again.',
      );
      expect(
        store.saved,
        const Preferences(display: DisplayPreferences(highContrast: false)),
      );
      expect(await _highContrastState(tester), 'Off');
      await _scrollTo(tester, const Key('settings-done'));
      await returnToBoard(tester);
      expect(paletteOnBoard(tester).isHighContrast, isFalse);
    });
  });

  group('both answers to an import are in view at once', () {
    for (final size in const [Size(360, 800), Size(390, 844)]) {
      for (final language in [MenuLanguage.english, MenuLanguage.vietnamese]) {
        testWidgets('on a phone of ${size.width} by ${size.height} points, in '
            '${language.name}', (tester) async {
          store.saved = Preferences(menuLanguage: language);
          files.fileToOpen = BackupFormat.encode(
            Backup(
              preferences: const Preferences(
                display: DisplayPreferences(highContrast: true),
              ),
              library: fullLibrary(),
              media: {
                samplePhoto: samplePhotoBytes,
                sampleRecording: sampleRecordingBytes,
              },
            ),
          );
          await pumpCareBridge(
            tester,
            size: size,
            store: store,
            boardStore: FakeBoardLibraryStore(fullLibrary()),
            backupFiles: files,
          );
          await holdSettingsButton(tester);
          await _tapInSettings(tester, _import);
          for (final key in ['import-cancel', 'import-confirm']) {
            final answer = tester.getRect(find.byKey(Key(key)));
            expect(answer.bottom, lessThan(size.height - 24), reason: key);
          }
        });
      }
    }
  });

  testWidgets('an import can be undone where it was made', (tester) async {
    const undo = Key('backup-undo-import');
    files.fileToOpen = _backupOf(highContrast: true);
    await openSettings(tester);
    await _tapInSettings(tester, _import);
    expect(find.byKey(undo), findsNothing);
    await tester.tap(find.byKey(const Key('import-confirm')));
    await tester.pumpAndSettle();
    expect(await _highContrastState(tester), 'On');

    await _tapInSettings(tester, undo);
    expect(
      _status(tester),
      'Import undone. Your settings and choices are as they were before it.',
    );
    expect(find.byKey(undo), findsNothing);
    expect(await _highContrastState(tester), 'Off');
    expect(store.saved, const Preferences());
  });

  testWidgets('an import can still be undone after a look at the board', (
    tester,
  ) async {
    const undo = Key('backup-undo-import');
    files.fileToOpen = _backupOf(highContrast: true);
    await openSettings(tester);
    await _tapInSettings(tester, _import);
    await tester.tap(find.byKey(const Key('import-confirm')));
    await tester.pumpAndSettle();
    await _scrollTo(tester, const Key('settings-done'));
    await returnToBoard(tester);
    expect(paletteOnBoard(tester).isHighContrast, isTrue);

    await holdSettingsButton(tester);
    await _tapInSettings(tester, undo);
    expect(_status(tester), startsWith('Import undone.'));
    expect(find.byKey(undo), findsNothing);
    expect(store.saved, const Preferences());
  });

  group('what an export or import did is in view at once', () {
    const sizes = {
      'phone': (Size(390, 844), 1.0),
      'small phone at 2x text': (Size(320, 568), 2.0),
      'phone landscape at 2x text': (Size(844, 390), 2.0),
      'tablet landscape': (Size(1024, 768), 1.0),
    };
    sizes.forEach((name, layout) {
      final (size, textScale) = layout;
      testWidgets('$name, with the buttons at the edge of the screen', (
        tester,
      ) async {
        const status = Key('backup-status');
        const undo = Key('backup-undo-import');
        final screen = Offset.zero & size;
        bool isInView(Key key) =>
            screen.expandToInclude(tester.getRect(find.byKey(key))) == screen &&
            find.byKey(key).hitTestable().evaluate().isNotEmpty;
        Future<void> tapAtEdge(Key key) async {
          await Scrollable.ensureVisible(
            tester.element(find.byKey(key, skipOffstage: false)),
            alignment: 1,
          );
          await tester.pumpAndSettle();
          await tester.tap(find.byKey(key));
          await tester.pumpAndSettle();
        }

        files.fileToOpen = _backupOf(highContrast: true);
        await openSettings(tester, size: size, textScale: textScale);
        await tapAtEdge(_export);
        expect(isInView(status), isTrue);

        await tapAtEdge(_import);
        await tester.ensureVisible(find.byKey(const Key('import-confirm')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('import-confirm')));
        await tester.pumpAndSettle();
        expect(_status(tester), startsWith('Backup imported.'));
        expect(isInView(status), isTrue);
        expect(isInView(undo), isTrue);

        await tapAtEdge(undo);
        expect(_status(tester), startsWith('Import undone.'));
        expect(isInView(status), isTrue);
      });
    });
  });

  testWidgets('importing an older backup without choices says that they '
      'stay', (tester) async {
    files.fileToOpen = utf8.encode(
      '{"format": "carebridge.board-backup", "schemaVersion": 1, '
      '"settings": {"highContrast": true}}',
    );
    await openSettings(tester);
    await _tapInSettings(tester, _import);
    await tester.tap(find.byKey(const Key('import-confirm')));
    await tester.pumpAndSettle();
    expect(
      _status(tester),
      'Backup imported. High contrast is now as in the backup. '
      'Your choices stay the same.',
    );
    expect(await _highContrastState(tester), 'On');
  });

  testWidgets('feedback is cleared when settings are opened again', (
    tester,
  ) async {
    await openSettings(tester);
    await _tapInSettings(tester, _export);
    expect(find.byKey(const Key('backup-status')), findsOneWidget);
    await _scrollTo(tester, const Key('settings-done'));
    await returnToBoard(tester);
    await holdSettingsButton(tester);
    await _scrollTo(tester, _import);
    expect(find.byKey(const Key('backup-status')), findsNothing);
  });

  group('accessibility', () {
    testWidgets('actions, heading, and feedback are labeled for screen '
        'readers', (tester) async {
      final semantics = tester.ensureSemantics();
      files.fileToOpen = _backupOf(highContrast: true);
      await openSettings(tester);
      await _scrollTo(tester, _import);

      expect(
        tester.getSemantics(find.bySemanticsLabel('Backup')),
        isSemantics(label: 'Backup', isHeader: true),
      );
      for (final label in ['Export board backup', 'Import board backup']) {
        expect(
          tester.getSemantics(find.bySemanticsLabel(label)),
          isSemantics(
            label: label,
            isButton: true,
            hasEnabledState: true,
            isEnabled: true,
            hasTapAction: true,
            isFocusable: true,
          ),
        );
      }

      await _tapInSettings(tester, _import);
      for (final label in ['Keep what is here now', 'Use the backup']) {
        expect(
          tester.getSemantics(find.bySemanticsLabel(label)),
          isSemantics(label: label, isButton: true, hasTapAction: true),
        );
      }
      await tester.tap(find.byKey(const Key('import-cancel')));
      await tester.pumpAndSettle();

      expect(
        tester.getSemantics(
          find.bySemanticsLabel('Import cancelled. Nothing was changed.'),
        ),
        isSemantics(isLiveRegion: true),
      );
      semantics.dispose();
    });

    testWidgets('backup buttons and confirmation buttons are large targets', (
      tester,
    ) async {
      files.fileToOpen = _backupOf(highContrast: false);
      await openSettings(tester);
      await _scrollTo(tester, _import);
      for (final key in [_export, _import]) {
        expect(
          tester.getSize(find.byKey(key)).height,
          greaterThanOrEqualTo(72),
        );
      }
      await _tapInSettings(tester, _import);
      for (final key in ['import-cancel', 'import-confirm']) {
        expect(
          tester.getSize(find.byKey(Key(key))).height,
          greaterThanOrEqualTo(72),
        );
      }
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
    });

    testWidgets('the confirmation uses the high contrast palette', (
      tester,
    ) async {
      store.saved = const Preferences(
        display: DisplayPreferences(highContrast: true),
      );
      files.fileToOpen = _backupOf(highContrast: false);
      await openSettings(tester);
      await _tapInSettings(tester, _import);
      expect(
        find.text('High contrast: On now, Off after import.'),
        findsOneWidget,
      );
      final dialog = tester.widget<AlertDialog>(find.byKey(_dialog));
      expect(dialog.backgroundColor, Colors.white);
      expect(
        (dialog.shape! as RoundedRectangleBorder).side.color,
        Colors.black,
      );
    });

    for (final disableAnimations in [false, true]) {
      testWidgets(
        'the confirmation ${disableAnimations ? 'appears at once '
                  'with reduced motion' : 'animates normally'}',
        (tester) async {
          files.fileToOpen = _backupOf(highContrast: true);
          await openSettings(tester, disableAnimations: disableAnimations);
          await _scrollTo(tester, _import);
          await tester.tap(find.byKey(_import));
          await tester.pump();
          await tester.pump();
          expect(find.byKey(_dialog), findsOneWidget);
          expect(
            _dialogAnimation(tester).isCompleted,
            disableAnimations,
            reason: 'fully shown in its first frame only with reduced motion',
          );
          await tester.pumpAndSettle();
        },
      );
    }

    final layouts = {
      'small phone at 3x text': (const Size(320, 568), 3.0),
      'phone landscape at 2x text': (const Size(844, 390), 2.0),
      'tablet at 2x text': (const Size(1024, 1366), 2.0),
      'tablet landscape': (const Size(1366, 1024), 1.0),
    };
    layouts.forEach((name, layout) {
      final (size, textScale) = layout;
      testWidgets('$name: backup and its confirmation stay usable', (
        tester,
      ) async {
        files.fileToOpen = _backupOf(highContrast: true);
        await openSettings(tester, size: size, textScale: textScale);
        expect(tester.takeException(), isNull);
        await _tapInSettings(tester, _import);
        expect(tester.takeException(), isNull);
        expect(find.text('Replace boards and settings?'), findsOneWidget);
        expectWholeWords(tester);
        await tester.ensureVisible(find.byKey(const Key('import-confirm')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('import-confirm')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(
          store.saved,
          const Preferences(display: DisplayPreferences(highContrast: true)),
        );
        for (final key in ['backup-status', 'backup-undo-import']) {
          await _scrollTo(tester, Key(key));
          expect(find.byKey(Key(key)).hitTestable(), findsOneWidget);
        }
      });
    });
  });
}
