// The caregiver's boards: loaded without blocking, changed only once saved,
// always usable when storage misbehaves, and never lost by a mistake.
import 'dart:async';

import 'package:carebridge/application/board_library_controller.dart';
import 'package:carebridge/application/preferences_controller.dart';
import 'package:carebridge/domain/board/board.dart';
import 'package:carebridge/domain/board/board_library.dart';
import 'package:carebridge/domain/board/board_problem.dart';
import 'package:carebridge/domain/preferences/preferences.dart';
import 'package:carebridge/domain/vocabulary/ready_made_boards.dart';
import 'package:carebridge/services/board_library_store.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_board_library_store.dart';
import '../support/fake_preferences_store.dart';
import '../support/sample_boards.dart';

void main() {
  late FakeBoardLibraryStore store;
  late FakePreferencesStore preferencesStore;
  late PreferencesController preferences;
  late BoardLibraryController controller;
  late DateTime time;
  final original = ReadyMadeBoards.originalLibrary();

  setUp(() {
    preferencesStore = FakePreferencesStore();
    preferences = PreferencesController(store: preferencesStore);
  });

  Future<void> start([BoardLibrary? saved]) async {
    store = FakeBoardLibraryStore(saved);
    time = DateTime.utc(2026, 9, 20);
    controller = BoardLibraryController(
      preferences: preferences,
      store: store,
      now: () => time,
    );
    await controller.load();
  }

  Future<BoardEditResult> hide(String id) => controller.edit(
    controller.active.id,
    (board) => board.withVisibility(id, visible: false),
  );

  bool isHidden(String id) => !controller.active.byId(id)!.isVisible;

  test('with nothing saved the original board is shown and nothing is '
      'written', () async {
    await start();
    expect(controller.library, original);
    expect(controller.condition, LibraryCondition.fine);
    expect(store.saveCount, 0);
  });

  test('saved boards are shown after loading, and a change cannot happen '
      'before', () async {
    store = FakeBoardLibraryStore(fullLibrary())..pendingLoad = Completer();
    controller = BoardLibraryController(preferences: preferences, store: store);
    final loading = controller.load();
    expect(controller.library, original);
    expect(controller.isLoaded, isFalse);
    expect((await hide('food')).outcome, BoardEditOutcome.ignored);
    expect(
      (await controller.import(original, Preferences.standard)).outcome,
      BoardEditOutcome.ignored,
    );
    expect(store.saveCount, 0);
    store.pendingLoad!.complete();
    await loading;
    expect(controller.library, fullLibrary());
    expect(controller.active.id, 'board-2');
  });

  test('boards that cannot be read are reported, left alone, and replaced '
      'only by a change', () async {
    store = FakeBoardLibraryStore()..savedText = '{"active';
    controller = BoardLibraryController(preferences: preferences, store: store);
    await controller.load();
    expect(controller.library, original);
    expect(controller.condition, LibraryCondition.unreadable);
    expect(store.savedText, '{"active');
    expect((await hide('food')).isSaved, isTrue);
    expect(controller.condition, LibraryCondition.fine);
    expect(store.saved, controller.library);
  });

  test('boards recovered from an earlier version are reported until the '
      'next save', () async {
    store = FakeBoardLibraryStore(fullLibrary())
      ..condition = LibraryCondition.recovered;
    controller = BoardLibraryController(preferences: preferences, store: store);
    await controller.load();
    expect(controller.condition, LibraryCondition.recovered);
    expect(controller.library, fullLibrary());
    // Even one that changes nothing makes them the saved boards again.
    await controller.change((library) => library);
    expect(controller.condition, LibraryCondition.fine);
    expect(store.saveCount, 1);
  });

  group('changes', () {
    setUp(start);

    test('are saved, then shown, and survive a restart', () async {
      final result = await hide('food');
      expect(result.outcome, BoardEditOutcome.saved);
      expect(result.kind, BoardEditKind.change);
      expect(controller.lastResult, result);
      await controller.edit(
        controller.active.id,
        (board) => board.withMoved('finished', -5),
      );
      expect(controller.active.choices.first.id, 'finished');

      final restarted = BoardLibraryController(
        preferences: preferences,
        store: store,
      );
      await restarted.load();
      expect(restarted.library, controller.library);
      expect(restarted.active.byId('food')!.isVisible, isFalse);
    });

    test('that cannot be saved change nothing', () async {
      await hide('food');
      final before = controller.library;
      store.saveError = StateError('disk full');
      expect((await hide('drink')).outcome, BoardEditOutcome.saveFailed);
      expect((await controller.undo()).outcome, BoardEditOutcome.saveFailed);
      expect(controller.library, same(before));
      expect(store.saved, before);
      expect(controller.isSaving, isFalse);
      store.saveError = null;
      expect((await controller.undo()).isSaved, isTrue);
      expect(isHidden('food'), isFalse);
    });

    test('that are invalid are refused with the reason', () async {
      for (final id in ['drink', 'drive', 'help', 'rest', 'finished']) {
        await hide(id);
      }
      final saves = store.saveCount;
      final result = await hide('food');
      expect(result.outcome, BoardEditOutcome.rejected);
      expect(result.problem, BoardProblem.noneVisible);
      final unknown = await controller.edit('board-9', (board) => board);
      expect(unknown.problem, BoardProblem.unknownBoard);
      expect(store.saveCount, saves);
    });

    test('asked for while another is saving are ignored', () async {
      store.pendingSave = Completer();
      var isShownAsSaving = false;
      controller.addListener(() => isShownAsSaving |= controller.isSaving);
      final first = hide('food');
      expect(controller.isSaving, isTrue);
      expect(isShownAsSaving, isTrue);
      expect((await hide('drink')).outcome, BoardEditOutcome.ignored);
      expect((await controller.undo()).outcome, BoardEditOutcome.ignored);
      expect(controller.library, original, reason: 'not saved yet');
      store.pendingSave!.complete();
      expect((await first).outcome, BoardEditOutcome.saved);
      expect(isHidden('food'), isTrue);
      expect(isHidden('drink'), isFalse);
      expect(store.saveCount, 1);
    });

    test('have a result until it is no longer needed', () async {
      await hide('food');
      expect(controller.lastResult?.isSaved, isTrue);
      var notifications = 0;
      controller.addListener(() => notifications++);
      controller.clearResult();
      expect(controller.lastResult, isNull);
      expect(notifications, 1);
      controller.clearResult();
      expect(notifications, 1, reason: 'nothing on the screen changes');
    });

    test('of nothing are fine and are not saved', () async {
      expect((await controller.change((library) => library)).isSaved, isTrue);
      expect(store.saveCount, 0);
      expect(store.kept, isEmpty);
      expect(controller.canUndo, isFalse);
    });

    test('after disposal are ignored', () async {
      controller.dispose();
      expect((await hide('food')).outcome, BoardEditOutcome.ignored);
      expect(store.saveCount, 0);
    });
  });

  group('undo', () {
    setUp(start);

    test('goes back one change at a time, and redo forward again', () async {
      expect(controller.canUndo, isFalse);
      expect((await controller.undo()).outcome, BoardEditOutcome.ignored);
      await hide('food');
      await hide('drink');

      final undone = await controller.undo();
      expect(undone.kind, BoardEditKind.undo);
      expect(isHidden('drink'), isFalse);
      expect(isHidden('food'), isTrue);
      expect(store.saved, controller.library);

      expect((await controller.redo()).kind, BoardEditKind.redo);
      expect(isHidden('drink'), isTrue);

      await controller.undo();
      await controller.undo();
      expect(controller.library, original);
      expect(controller.canUndo, isFalse);
      expect(controller.canRedo, isTrue);

      await hide('rest');
      expect(controller.canRedo, isFalse, reason: 'a new change was made');
    });

    test('remembers a limited number of changes', () async {
      for (var i = 0; i <= BoardLibraryController.maxUndoSteps; i++) {
        await controller.edit(
          controller.active.id,
          (board) => board.withName('Name $i'),
        );
      }
      while (controller.canUndo) {
        await controller.undo();
      }
      expect(controller.active.name, 'Name 0');
    });
  });

  group('earlier versions', () {
    setUp(start);

    test('are kept once before the first change of each visit', () async {
      controller.beginVisit();
      await hide('food');
      await hide('drink');
      expect(store.kept.single.library, original);
      expect(store.kept.single.reason, VersionReason.changes);
      expect(store.kept.single.savedAt, time);

      final afterFirstVisit = controller.library;
      controller.beginVisit();
      expect(controller.lastResult, isNull);
      await hide('rest');
      expect(store.kept.last.library, afterFirstVisit);
      expect(store.kept, hasLength(2));
    });

    test('that cannot be kept never prevent a change', () async {
      store.keepError = StateError('disk full');
      expect((await hide('food')).isSaved, isTrue);
    });

    test('can be restored, which can be undone', () async {
      controller.beginVisit();
      await hide('food');
      final changed = controller.library;
      final version = (await controller.versions()).single;
      final result = await controller.restore(version);
      expect(result.kind, BoardEditKind.restore);
      expect(controller.library, original);
      expect(store.kept.last.library, changed);
      expect(store.kept.last.reason, VersionReason.restore);
      await controller.undo();
      expect(controller.library, changed);
    });

    for (final (what, replace) in [
      ('restoring', () => controller.restore(store.kept.first)),
      ('starting over', () => controller.startOver()),
    ]) {
      test('$what does nothing unless the boards could be kept', () async {
        await hide('food');
        final before = controller.library;
        store.keepError = StateError('disk full');
        expect((await replace()).outcome, BoardEditOutcome.saveFailed);
        expect(controller.library, before);
        expect(store.saved, before);
      });
    }

    test('starting over brings back the original choices', () async {
      await hide('food');
      final changed = controller.library;
      expect((await controller.startOver()).kind, BoardEditKind.startOver);
      expect(controller.library, original);
      expect(store.kept.last.library, changed);
      expect(store.kept.last.reason, VersionReason.reset);
    });
  });

  group('importing', () {
    const settings = Preferences(menuLanguage: MenuLanguage.vietnamese);
    setUp(start);

    /// In memory and in storage.
    void expectBoth(BoardLibrary boards, Preferences? settings) {
      expect(controller.library, boards);
      expect(store.saved, boards);
      expect(preferences.preferences, settings);
      expect(preferencesStore.saved, settings);
    }

    test('replaces boards and settings, and undo and redo do too', () async {
      final result = await controller.import(fullLibrary(), settings);
      expect(result.isSaved, isTrue);
      expect(result.kind, BoardEditKind.import);
      expectBoth(fullLibrary(), settings);
      expect(store.kept.single.library, original);
      expect(store.kept.single.reason, VersionReason.import);
      expect(controller.canUndoImport, isTrue);

      await controller.undo();
      expectBoth(original, Preferences.standard);
      expect(controller.canUndoImport, isFalse);
      await controller.redo();
      expectBoth(fullLibrary(), settings);
      expect(controller.canUndoImport, isTrue);
    });

    test('changes made since are undone one by one, the settings with the '
        'import', () async {
      await controller.import(fullLibrary(), settings);
      await controller.edit('board-1', (board) => board.withName('Other'));
      expect(controller.canUndoImport, isFalse);
      await controller.undo();
      expectBoth(fullLibrary(), settings);
      await controller.undo();
      expectBoth(original, Preferences.standard);
    });

    test('other settings alone are imported as well', () async {
      await controller.import(original, settings);
      expectBoth(original, settings);
      await controller.undo();
      expectBoth(original, Preferences.standard);
    });

    test('changes neither when one of them cannot be saved', () async {
      await controller.edit('board-1', (board) => board.withName('Mine'));
      final mine = controller.library;
      final before = preferences.preferences;
      for (final fail in <void Function(Object?)>[
        (error) => store.keepError = error,
        (error) => store.saveError = error,
        (error) => store.replaceError = error,
        (error) => preferencesStore.saveError = error,
      ]) {
        controller.beginVisit();
        fail(StateError('disk full'));
        final result = await controller.import(fullLibrary(), settings);
        expect(result.outcome, BoardEditOutcome.saveFailed);
        expect(controller.library, mine);
        expect(store.saved, mine);
        expect(preferences.preferences, before);
        expect(preferencesStore.saved, anyOf(isNull, before));
        expect(controller.canUndoImport, isFalse);
        fail(null);
      }
    });

    test('refuses an invalid library', () async {
      final broken = BoardLibrary(
        boards: [boardOf(const [])],
        activeId: 'board-1',
      );
      final result = await controller.import(broken, settings);
      expect(result.outcome, BoardEditOutcome.rejected);
      expect(store.saveCount, 0);
      expect(preferencesStore.saveCount, 0);
      expect(controller.isSaving, isFalse);
    });
  });

  test('erasing deletes everything and shows the original board', () async {
    await start(fullLibrary());
    await controller.edit('board-1', (board) => board.withName('Other'));
    await controller.edit('board-1', (board) => board.withName('Another'));
    await controller.undo();
    expect((controller.canUndo, controller.canRedo), (true, true));
    await controller.erase();
    expect(controller.library, original);
    expect(store.savedText, isNull);
    expect(store.kept, isEmpty);
    expect((controller.canUndo, controller.canRedo), (false, false));
    expect(controller.lastResult, isNull);
    // What comes after it begins afresh, with an earlier version of its own.
    await hide('food');
    expect(store.kept.single.library, original);
  });

  test('nothing changes while everything is erased, which would bring the '
      'boards back', () async {
    await start(fullLibrary());
    store.pendingSave = Completer();
    final erasing = controller.erase();
    expect((await controller.startOver()).outcome, BoardEditOutcome.ignored);
    store.pendingSave!.complete();
    await erasing;
    expect(store.savedText, isNull);
  });

  test('erasing also ends the warning about damaged boards', () async {
    store = FakeBoardLibraryStore(fullLibrary())
      ..condition = LibraryCondition.recovered;
    controller = BoardLibraryController(preferences: preferences, store: store);
    await controller.load();
    expect(controller.condition, LibraryCondition.recovered);
    await controller.erase();
    expect(controller.condition, LibraryCondition.fine);
  });

  test('boards that cannot be erased are still shown', () async {
    await start(fullLibrary());
    store.eraseError = StateError('io');
    await expectLater(controller.erase(), throwsStateError);
    expect(controller.library, fullLibrary());
    expect((await controller.startOver()).isSaved, isTrue);
  });

  test('nothing is erased while a change is saving, which would bring the '
      'boards back', () async {
    await start(fullLibrary());
    store.pendingSave = Completer();
    final saving = controller.startOver();
    await expectLater(controller.erase(), throwsStateError);
    expect(store.saved, fullLibrary());
    store.pendingSave!.complete();
    expect((await saving).isSaved, isTrue);
    await controller.erase();
    expect(store.savedText, isNull);
  });

  test('without a store boards are kept in memory', () async {
    controller = BoardLibraryController(preferences: preferences);
    expect(controller.isLoaded, isTrue);
    expect((await hide('food')).isSaved, isTrue);
    expect(await controller.versions(), isEmpty);
    expect(
      controller.active.slotsIn(BoardPlace.home),
      hasLength(original.active.choices.length - 1),
    );
  });
}
