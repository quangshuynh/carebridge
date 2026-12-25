import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';

/// What a file kept for a board is. [extension] is part of the saved format.
enum MediaKind {
  photo('jpg'),
  recording('m4a');

  const MediaKind(this.extension);
  final String extension;
}

/// The name of a photograph or recording kept on the device. It is made from
/// the file's content, so the same file always has the same name, a file is
/// never overwritten by a different one, and a damaged file is noticed.
@immutable
class MediaRef {
  const MediaRef._(this.kind, this.digest);

  factory MediaRef.of(MediaKind kind, List<int> bytes) =>
      MediaRef._(kind, _digestOf(bytes));

  final MediaKind kind;

  /// The first 128 bits of the content's SHA-256, as 32 lowercase hex digits.
  final String digest;

  static final _name = RegExp(r'^([0-9a-f]{32})\.([a-z0-9]+)$');

  String get name => '$digest.${kind.extension}';

  /// Reads the output of [name]. Null for anything else, so a file name from
  /// a backup can never point outside CareBridge's own folder.
  static MediaRef? parse(String name) {
    final match = _name.firstMatch(name);
    if (match == null) return null;
    for (final kind in MediaKind.values) {
      if (kind.extension == match[2]) return MediaRef._(kind, match[1]!);
    }
    return null;
  }

  static final _mention = RegExp(
    '[0-9a-f]{32}\\.(?:${[for (final kind in MediaKind.values) kind.extension].join('|')})',
  );

  /// Every file named anywhere in [text], whatever else it is, so also in
  /// saved boards that are damaged or from a newer CareBridge.
  static Set<MediaRef> mentionedIn(String text) => {
    for (final match in _mention.allMatches(text)) ?parse(match[0]!),
  };

  bool matches(List<int> bytes) => _digestOf(bytes) == digest;

  static String _digestOf(List<int> bytes) =>
      sha256.convert(bytes).toString().substring(0, 32);

  @override
  bool operator ==(Object other) =>
      other is MediaRef && other.kind == kind && other.digest == digest;

  @override
  int get hashCode => Object.hash(kind, digest);

  @override
  String toString() => 'MediaRef($name)';
}
