import 'dart:async';

import 'package:carebridge/application/settings_code_controller.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_settings_code_store.dart';

void main() {
  late FakeSettingsCodeStore store;
  late SettingsCodeController controller;
  late int notifications;

  void create([String? savedDigits]) {
    store = FakeSettingsCodeStore(savedDigits);
    controller = SettingsCodeController(store: store);
    notifications = 0;
    controller.addListener(() => notifications++);
  }

  test('there is no code at first, and anything opens settings', () async {
    create();
    await controller.load();
    expect(controller.isOn, isFalse);
    expect(controller.matches('1234'), isTrue);
    expect(notifications, 0);
  });

  test('a saved code is asked for once it is read', () async {
    create('1234');
    await controller.load();
    expect(controller.isOn, isTrue);
    expect(controller.matches('1234'), isTrue);
    expect(controller.matches('4321'), isFalse);
    expect(notifications, 1);
  });

  test('a code that cannot be read never locks anyone out', () async {
    create('1234');
    store.loadError = const FormatException('damaged');
    await controller.load();
    expect(controller.isOn, isFalse);
  });

  test(
    'turning on, changing, and turning off are kept after a restart',
    () async {
      create();
      expect(await controller.turnOn('1234'), isTrue);
      expect(controller.matches('1234'), isTrue);
      expect(await controller.turnOn('5678'), isTrue);
      expect(controller.matches('1234'), isFalse);

      final restarted = SettingsCodeController(store: store);
      await restarted.load();
      expect(restarted.matches('5678'), isTrue);
      expect(restarted.matches('1234'), isFalse);

      expect(await restarted.turnOff(), isTrue);
      expect(restarted.isOn, isFalse);
      expect(store.saved, isNull);
    },
  );

  test('a code that cannot be saved changes nothing', () async {
    create('1234');
    await controller.load();
    store.saveError = StateError('disk full');
    expect(await controller.turnOn('5678'), isFalse);
    expect(controller.matches('1234'), isTrue);
    expect(controller.matches('5678'), isFalse);
  });

  test('a code that cannot be removed is still on', () async {
    create('1234');
    await controller.load();
    store.eraseError = StateError('disk full');
    expect(await controller.turnOff(), isFalse);
    expect(controller.isOn, isTrue);
    await expectLater(controller.erase(), throwsStateError);
    expect(controller.isOn, isTrue);
  });

  test('a code set or removed before the saved one is read wins', () async {
    for (final digits in ['5678', null]) {
      create('1234');
      store.pendingLoad = Completer();
      final loading = controller.load();
      digits == null
          ? await controller.erase()
          : await controller.turnOn(digits);
      store.pendingLoad!.complete();
      await loading;
      expect(controller.isOn, digits != null);
      expect(controller.matches('1234'), digits == null);
    }
  });

  test('without a store the code lasts until CareBridge is closed', () async {
    controller = SettingsCodeController();
    await controller.load();
    expect(await controller.turnOn('1234'), isTrue);
    expect(controller.matches('4321'), isFalse);
    expect(await controller.turnOff(), isTrue);
    expect(controller.isOn, isFalse);
  });

  test('a save that ends after the app is gone is harmless', () async {
    create();
    final saving = controller.turnOn('1234');
    controller.dispose();
    expect(await saving, isTrue);
  });
}
