import 'package:carebridge/domain/settings_code.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a code is exactly four digits', () {
    for (final code in ['0000', '1234', '9876']) {
      expect(SettingsCode.isCode(code), isTrue, reason: code);
    }
    for (final text in ['', '123', '12345', '12a4', ' 123', '１２３４']) {
      expect(SettingsCode.isCode(text), isFalse, reason: text);
      expect(() => SettingsCode.of(text), throwsArgumentError, reason: text);
    }
  });

  test('only the same digits match', () {
    final code = SettingsCode.of('0420');
    expect(code.matches('0420'), isTrue);
    for (final other in ['0421', '420', '4200', '0', '']) {
      expect(code.matches(other), isFalse, reason: other);
    }
  });

  test('the same digits are never kept the same way twice', () {
    final first = SettingsCode.of('1234');
    final second = SettingsCode.of('1234');
    expect(first.salt, isNot(second.salt));
    expect(first.hash, isNot(second.hash));
    // The code of one device does not open another by its hash alone.
    expect(
      SettingsCode(salt: first.salt, hash: second.hash).matches('1234'),
      isFalse,
    );
  });

  test('neither the code nor an error about it says what the digits are', () {
    final code = SettingsCode.of('8361');
    for (final text in ['$code', code.salt]) {
      expect(text, isNot(contains('8361')));
    }
    expect(
      () => SettingsCode.of('83617'),
      throwsA(predicate((error) => !'$error'.contains('8361'))),
    );
  });
}
