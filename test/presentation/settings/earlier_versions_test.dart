// Earlier versions of the boards: what each one holds, and bringing one back.
import 'dart:async';

import 'package:carebridge/domain/board/board_library.dart';
import 'package:carebridge/domain/preferences/preferences.dart';
import 'package:carebridge/services/board_library_store.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/board_harness.dart';
import '../../support/editor_harness.dart';
import '../../support/fake_board_library_store.dart';
import '../../support/fake_preferences_store.dart';
import '../../support/sample_boards.dart';
import '../../support/sdk_fonts.dart';
import '../../support/settings_harness.dart';

const _versions = Key('versions-list');
const _version = Key('version-list');

final _now = libraryOf([englishChoice('food'), englishChoice('drink')]);

/// Two boards, the second one in use.
final _earlier = BoardLibrary(
  activeId: 'board-2',
  boards: [
    boardOf([englishChoice('rest')], name: 'Home'),
    boardOf([englishChoice('bus')], id: 'board-2', name: 'School'),
  ],
);

/// A store whose versions can be slow or impossible to read.
class _VersionsStore extends FakeBoardLibraryStore {
  _VersionsStore() : super(_now);

  Completer<void>? pendingVersions;
  Object? versionsError;

  @override
  Future<List<LibraryVersion>> versions() async {
    await pendingVersions?.future;
    if (versionsError != null) throw versionsError!;
    return super.versions();
  }
}

void main() {
  setUpAll(loadSdkFonts);

  late _VersionsStore store;

  setUp(() => store = _VersionsStore());

  Future<void> keep(
    BoardLibrary library, {
    VersionReason reason = VersionReason.changes,
    required DateTime at,
  }) => store.keepVersion(library, reason: reason, at: at);

  Future<void> openVersions(WidgetTester tester) async {
    await pumpCareBridge(
      tester,
      boardStore: store,
      now: () => DateTime(2026, 12, 9, 10),
    );
    await openFromSettings(tester, const Key('settings-versions'));
  }

  /// Keeps one version and opens it.
  Future<void> openVersion(WidgetTester tester) async {
    await keep(_earlier, at: DateTime(2026, 12, 8, 14, 30));
    await openVersions(tester);
    await tapIn(tester, _versions, const Key('versions-row-version-1'));
  }

  String wordsIn(WidgetTester tester, Key key) => [
    for (final text in tester.widgetList<Text>(
      find.descendant(of: find.byKey(key), matching: find.byType(Text)),
    ))
      text.data,
  ].join(' ');

  testWidgets('settings say when an earlier version had to be used, and where '
      'the others are, until something is saved', (tester) async {
    store.condition = LibraryCondition.recovered;
    await keep(_earlier, at: DateTime(2026, 12, 8));
    await pumpCareBridge(tester, boardStore: store);
    await holdSettingsButton(tester);
    const problem = Key('settings-load-problem');
    expect(
      statusOf(tester, problem),
      'The saved boards could not be read, so the newest earlier version is '
      'used. Others are under “Earlier versions”.',
    );
    await tapIn(tester, settingsList, const Key('settings-versions'));
    await tapIn(tester, _versions, const Key('versions-row-version-1'));
    await tapIn(tester, _version, const Key('version-bring-back'));
    await answer(tester, const Key('version-confirm'));
    await goBack(tester);
    expect(find.byKey(settingsList), findsOneWidget);
    expect(find.byKey(problem, skipOffstage: false), findsNothing);
  });

  testWidgets('lists the newest first under its day, with the time, the '
      'reason, and every board with how many choices it had', (tester) async {
    final semantics = tester.ensureSemantics();
    await keep(_now, at: DateTime(2026, 12, 7, 9, 5));
    await keep(
      _now,
      reason: VersionReason.import,
      at: DateTime(2026, 12, 8, 8),
    );
    await keep(
      _earlier,
      reason: VersionReason.reset,
      at: DateTime(2026, 12, 8, 14, 30),
    );
    await openVersions(tester);
    for (final (id, label) in [
      (
        'version-3',
        '2:30 PM. Before starting over. Home (1 choice), School (1 choice)',
      ),
      (
        'version-2',
        '8:00 AM. Before a backup was imported. Test board (2 choices)',
      ),
      (
        'version-1',
        '9:05 AM. Before changes in settings. Test board (2 choices)',
      ),
    ]) {
      expect(
        tester.getSemantics(find.byKey(Key('versions-row-$id'))),
        isSemantics(label: label, isButton: true, hasTapAction: true),
      );
    }
    double top(Finder finder) => tester.getTopLeft(finder).dy;
    final places = [
      top(find.text('Tuesday, December 8, 2026')),
      top(find.byKey(const Key('versions-row-version-3'))),
      top(find.byKey(const Key('versions-row-version-2'))),
      top(find.text('Monday, December 7, 2026')),
      top(find.byKey(const Key('versions-row-version-1'))),
    ];
    expect(places, [...places]..sort());
    semantics.dispose();
  });

  testWidgets('a change made in settings can be found here afterwards', (
    tester,
  ) async {
    await pumpCareBridge(tester, boardStore: store);
    await openFromSettings(tester, const Key('settings-layout'));
    await tapIn(
      tester,
      const Key('layout-list'),
      const Key('layout-page-size-4'),
    );
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tapIn(tester, settingsList, const Key('settings-versions'));
    expect(find.text('Before changes in settings'), findsOneWidget);
    expect(store.kept.single.library, _now);
  });

  group('bringing one back', () {
    testWidgets('first shows exactly what comes back and what it replaces', (
      tester,
    ) async {
      await openVersion(tester);
      expect(find.text('Tuesday, December 8, 2026 at 2:30 PM'), findsOneWidget);
      await reveal(
        tester,
        _version,
        find.byKey(const Key('version-comes-back')),
      );
      expect(
        wordsIn(tester, const Key('version-comes-back')),
        allOf(contains('Home'), contains('School'), isNot(contains('Test'))),
      );
      await reveal(tester, _version, find.byKey(const Key('version-replaces')));
      expect(
        wordsIn(tester, const Key('version-replaces')),
        allOf(contains('Test board'), contains('2 choices')),
      );
      expect(store.saveCount, 0);
    });

    testWidgets('asks first; the board then shows it, and it can be undone', (
      tester,
    ) async {
      await openVersion(tester);
      await tapIn(tester, _version, const Key('version-bring-back'));
      expect(find.byKey(const Key('version-confirmation')), findsOneWidget);
      await answer(tester, const Key('version-cancel'));
      expect(store.saved, _now);

      await tapIn(tester, _version, const Key('version-bring-back'));
      await answer(tester, const Key('version-confirm'));
      expect(store.saved, _earlier);
      expect(boardController(tester).board, _earlier.active);
      // The list also has what was there until now.
      expect(find.byKey(const Key('versions-row-version-2')), findsOneWidget);
      expect(
        find.text('Before an earlier version was brought back'),
        findsOneWidget,
      );

      expect(
        statusOf(tester, const Key('versions-status')),
        startsWith('The earlier version is back.'),
      );
      await undo(tester);
      expect(store.saved, _now);
      await tapIn(tester, _versions, const Key('versions-back-to-board'));
      expect(boardOrder(tester), ['food', 'drink']);
    });

    testWidgets('keeps the preferences of now', (tester) async {
      const preferences = Preferences(
        display: DisplayPreferences(highContrast: true),
      );
      final preferencesStore = FakePreferencesStore(preferences);
      await keep(_earlier, at: DateTime(2026, 12, 8, 14, 30));
      await pumpCareBridge(tester, boardStore: store, store: preferencesStore);
      await openFromSettings(tester, const Key('settings-versions'));
      await tapIn(tester, _versions, const Key('versions-row-version-1'));
      await tapIn(tester, _version, const Key('version-bring-back'));
      await answer(tester, const Key('version-confirm'));
      expect(store.saved, _earlier);
      expect(careBridge(tester).preferences.preferences, preferences);
      expect(preferencesStore.saveCount, 0);
    });

    testWidgets('is off, with the reason, while it is the same as now', (
      tester,
    ) async {
      await keep(_now, at: DateTime(2026, 12, 8, 14, 30));
      await openVersions(tester);
      await tapIn(tester, _versions, const Key('versions-row-version-1'));
      await reveal(
        tester,
        _version,
        find.byKey(const Key('version-bring-back')),
      );
      expect(isEnabled(tester, const Key('version-bring-back')), isFalse);
      expect(find.textContaining('nothing to bring back'), findsOneWidget);
    });

    for (final (what, fail) in [
      (
        'the boards of now cannot be kept',
        (_VersionsStore store) => store.keepError = StateError('disk full'),
      ),
      (
        'it cannot be saved',
        (_VersionsStore store) => store.saveError = StateError('disk full'),
      ),
    ]) {
      testWidgets('changes nothing and says so when $what', (tester) async {
        await openVersion(tester);
        fail(store);
        await tapIn(tester, _version, const Key('version-bring-back'));
        await answer(tester, const Key('version-confirm'));
        expect(
          statusOf(tester, const Key('version-status')),
          contains('could not be saved'),
        );
        expect(store.saved, _now);
        expect(careBridge(tester).library.library, _now);
        // It was said there, so the list does not repeat it.
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('versions-status')), findsNothing);
      });
    }

    testWidgets('works with a keyboard alone', (tester) async {
      await keep(_earlier, at: DateTime(2026, 12, 8, 14, 30));
      await openVersions(tester);
      for (final key in ['versions-row-version-1', 'version-bring-back']) {
        await tabTo(tester, Key(key));
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();
      }
      await tabTo(tester, const Key('version-confirm'));
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(store.saved, _earlier);
    });
  });

  testWidgets('says so while versions are read, and when there is none', (
    tester,
  ) async {
    store.pendingVersions = Completer();
    await openVersions(tester);
    expect(find.byKey(const Key('versions-reading')), findsOneWidget);
    store.pendingVersions!.complete();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('versions-reading')), findsNothing);
    expect(find.byKey(const Key('versions-none')), findsOneWidget);
  });

  testWidgets('says so when versions cannot be read, and reads them again when '
      'asked', (tester) async {
    await keep(_earlier, at: DateTime(2026, 12, 8, 14, 30));
    store.versionsError = StateError('unreadable');
    await openVersions(tester);
    expect(
      statusOf(tester, const Key('versions-failed')),
      contains('could not be read'),
    );
    store.versionsError = null;
    await tapIn(tester, _versions, const Key('versions-try-again'));
    expect(find.byKey(const Key('versions-failed')), findsNothing);
    expect(find.byKey(const Key('versions-row-version-1')), findsOneWidget);
  });

  for (final (name, size, textScale, preferences) in settingsPageSizes) {
    testWidgets('every page fits $name', (tester) async {
      await keep(_earlier, at: DateTime(2026, 12, 8, 14, 30));
      await keep(
        _earlier,
        reason: VersionReason.restore,
        at: DateTime(2026, 12, 9, 9, 45),
      );
      await pumpCareBridge(
        tester,
        size: size,
        textScale: textScale,
        boardStore: store,
        store: FakePreferencesStore(preferences),
      );
      await openFromSettings(tester, const Key('settings-versions'));
      await expectPageFits(tester, _versions);
      await tapIn(tester, _versions, const Key('versions-row-version-1'));
      await expectPageFits(tester, _version);
      await tapIn(tester, _version, const Key('version-bring-back'));
      expectWholeWords(tester);
      await answer(tester, const Key('version-confirm'));
      expect(store.saved, _earlier);
      await expectPageFits(tester, _versions);
    });
  }
}
