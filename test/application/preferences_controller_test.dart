import 'dart:async';

import 'package:carebridge/application/preferences_controller.dart';
import 'package:carebridge/domain/preferences/preferences.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_preferences_store.dart';

const _large = Preferences(
  display: DisplayPreferences(wordSize: WordSize.large),
);

void main() {
  late FakePreferencesStore store;
  late PreferencesController controller;
  late int notifications;

  void create([Preferences? saved]) {
    store = FakePreferencesStore(saved);
    controller = PreferencesController(store: store);
    notifications = 0;
    controller.addListener(() => notifications++);
  }

  test('starts with the standard preferences and uses saved ones once '
      'read', () async {
    create(_large);
    expect(controller.preferences, Preferences.standard);
    await controller.load();
    expect(controller.preferences, _large);
    expect(notifications, 1);
  });

  test('unreadable storage leaves the standard preferences', () async {
    create(_large);
    store.loadError = StateError('io');
    await controller.load();
    expect(controller.preferences, Preferences.standard);
    expect(notifications, 0);
  });

  test('a change applies at once and is saved', () async {
    create();
    final saving = controller.updateDisplay(
      (display) => display.copyWith(wordSize: WordSize.large),
    );
    expect(controller.preferences, _large);
    await saving;
    expect(store.saved, _large);
    await controller.updateSound((sound) => sound.copyWith(vibrates: false));
    await controller.updateTouch(
      (touch) => touch.copyWith(hold: HoldTime.short),
    );
    expect(store.saved!.display.wordSize, WordSize.large);
    expect(store.saved!.sound.vibrates, isFalse);
    expect(store.saved!.touch.hold, HoldTime.short);
  });

  test('changing nothing neither notifies nor saves', () async {
    create();
    await controller.update((preferences) => preferences);
    expect(notifications, 0);
    expect(store.saveCount, 0);
  });

  group('a change that cannot be saved', () {
    setUp(() async {
      create();
      expect(controller.isSaved, isTrue);
      store.saveError = StateError('disk full');
      await controller.update((_) => _large);
    });

    test('lasts for this session, and says that it is not saved', () {
      expect(controller.preferences, _large);
      expect(controller.isSaved, isFalse);
      // Once for the change, and once when it turned out not to be saved.
      expect(notifications, 2);
    });

    test('is saved with the next change', () async {
      store.saveError = null;
      await controller.updateSound((sound) => sound.copyWith(speaks: false));
      expect(controller.isSaved, isTrue);
      expect(store.saved!.display.wordSize, WordSize.large);
      expect(store.saved!.sound.speaks, isFalse);
      expect(notifications, 4);
    });

    test('can be tried again without changing anything', () async {
      await controller.update((_) => _large);
      expect(controller.isSaved, isFalse);
      expect(notifications, 2, reason: 'nothing new');
      store.saveError = null;
      await controller.update((_) => _large);
      expect(controller.isSaved, isTrue);
      expect(store.saved, _large);
      expect(notifications, 3);
    });

    test(
      'is no longer missing once everything is replaced or erased',
      () async {
        store.saveError = null;
        const other = Preferences(menuLanguage: MenuLanguage.vietnamese);
        await controller.replaceWith(other);
        expect(controller.isSaved, isTrue);

        store.saveError = StateError('disk full');
        await controller.update((_) => _large);
        expect(controller.isSaved, isFalse);
        await controller.erase();
        expect(controller.isSaved, isTrue);
      },
    );
  });

  test('a change made before the saved preferences are read wins, and every '
      'other one is as saved', () async {
    create(_large);
    store.pendingLoad = Completer();
    final loading = controller.load();
    await controller.updateSound((sound) => sound.copyWith(speaks: false));
    expect(controller.preferences.sound.speaks, isFalse, reason: 'at once');
    expect(store.saved, _large, reason: 'nothing saved is replaced yet');
    store.pendingLoad!.complete();
    await loading;
    for (final result in [controller.preferences, store.saved!]) {
      expect(result.sound.speaks, isFalse);
      expect(result.display.wordSize, WordSize.large);
    }
  });

  test('replacing everything before the saved preferences are read is '
      'final', () async {
    create(_large);
    store.pendingLoad = Completer();
    final loading = controller.load();
    await controller.updateSound((sound) => sound.copyWith(speaks: false));
    const other = Preferences(menuLanguage: MenuLanguage.vietnamese);
    await controller.replaceWith(other);
    store.pendingLoad!.complete();
    await loading;
    expect(controller.preferences, other);
    expect(store.saved, other);
  });

  test('replacing everything happens only once it is saved', () async {
    create();
    store.saveError = StateError('disk full');
    await expectLater(controller.replaceWith(_large), throwsStateError);
    expect(controller.preferences, Preferences.standard);
    expect(notifications, 0);
    store.saveError = null;
    await controller.replaceWith(_large);
    expect(controller.preferences, _large);
    expect(store.saved, _large);
  });

  test('erasing goes back to the standard preferences', () async {
    create(_large);
    await controller.load();
    await controller.erase();
    expect(controller.preferences, Preferences.standard);
    expect(store.saved, isNull);
  });

  test('nothing happens after disposal', () async {
    create();
    controller.dispose();
    await controller.update((_) => _large);
    expect(store.saveCount, 0);
    await expectLater(controller.replaceWith(_large), throwsStateError);
  });
}
