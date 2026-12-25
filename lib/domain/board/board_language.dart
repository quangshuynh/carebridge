import 'dart:ui' show Locale;

import 'package:flutter/foundation.dart';

/// A language a board can show and speak. [code] is part of the saved
/// format: add languages, but never change a code.
enum BoardLanguage {
  english('en', 'English'),
  vietnamese('vi', 'Tiếng Việt');

  const BoardLanguage(this.code, this.ownName);
  final String code;

  /// The language's name in itself, so it reads the same whatever language
  /// the menus use.
  final String ownName;

  Locale get locale => Locale(code);

  static BoardLanguage? byCode(String code) {
    for (final language in values) {
      if (language.code == code) return language;
    }
    return null;
  }
}

/// The languages a board shows and speaks, each in the order they are used.
/// Neither list is ever empty or repeats a language.
@immutable
class BoardLanguages {
  const BoardLanguages({required this.shown, required this.spoken});

  static const english = BoardLanguages(
    shown: [BoardLanguage.english],
    spoken: [BoardLanguage.english],
  );

  final List<BoardLanguage> shown;
  final List<BoardLanguage> spoken;

  /// Every language the board uses, shown or spoken.
  Set<BoardLanguage> get used => {...shown, ...spoken};

  bool get isValid =>
      shown.isNotEmpty &&
      spoken.isNotEmpty &&
      shown.toSet().length == shown.length &&
      spoken.toSet().length == spoken.length;

  BoardLanguages copyWith({
    List<BoardLanguage>? shown,
    List<BoardLanguage>? spoken,
  }) =>
      BoardLanguages(shown: shown ?? this.shown, spoken: spoken ?? this.spoken);

  @override
  bool operator ==(Object other) =>
      other is BoardLanguages &&
      listEquals(other.shown, shown) &&
      listEquals(other.spoken, spoken);

  @override
  int get hashCode =>
      Object.hash(Object.hashAll(shown), Object.hashAll(spoken));
}
