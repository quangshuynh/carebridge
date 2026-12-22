import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';

/// The digits asked for before settings open, kept only as a salted hash.
/// They guard against opening settings by accident; they are not security.
@immutable
class SettingsCode {
  const SettingsCode({required this.salt, required this.hash});

  factory SettingsCode.of(String digits) {
    // Says nothing about the digits: an error may end up in a log.
    if (!isCode(digits)) throw ArgumentError('Not $length digits.');
    final random = Random.secure();
    final salt = base64Encode([
      for (var i = 0; i < _saltBytes; i++) random.nextInt(256),
    ]);
    return SettingsCode(salt: salt, hash: _hash(digits, salt));
  }

  static const length = 4;
  static const _saltBytes = 16;
  static final _pattern = RegExp('^[0-9]{$length}\$');

  static bool isCode(String text) => _pattern.hasMatch(text);

  final String salt;
  final String hash;

  bool matches(String digits) => _hash(digits, salt) == hash;

  static String _hash(String digits, String salt) =>
      sha256.convert(utf8.encode('$salt$digits')).toString();
}
