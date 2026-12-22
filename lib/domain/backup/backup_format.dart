import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:archive/archive.dart' show getCrc32;
import 'package:flutter/foundation.dart';

import '../board/board_json.dart';
import '../board/board_library.dart';
import '../board/board_problem.dart';
import '../board/legacy_board.dart';
import '../board/media_ref.dart';
import '../preferences/preferences.dart';
import '../preferences/preferences_json.dart';
import '../strict_json.dart';
import '../vocabulary/ready_made_boards.dart';
import 'backup.dart';

/// The backup file: a ZIP with the settings and boards in `backup.json`,
/// followed by every photograph and recording the boards use, as
/// `media/<MediaRef.name>`. It is only ever data; nothing in it is run,
/// opened, or followed.
///
/// ```json
/// {
///   "format": "carebridge.board-backup",
///   "schemaVersion": 3,
///   "settings": {"display": {}, "sound": {}, "touch": {}, "menuLanguage": ""},
///   "library": {"active": "board-1", "boards": []}
/// }
/// ```
///
/// Nothing in the ZIP is compressed. Photographs and recordings would hardly
/// get smaller, and this way no file can unpack to more than its own size.
///
/// Versions 1 and 2 were a JSON file alone, from before there were
/// photographs, recordings, and several boards. They are still read. A later
/// version must keep `backup.json` first and uncompressed, so that this one
/// can tell a newer backup from a damaged one.
abstract final class BackupFormat {
  static const formatId = 'carebridge.board-backup';
  static const schemaVersion = 3;

  /// The whole file, small enough to hold in memory and check at once.
  static const maxBytes = 64 * 1024 * 1024;

  /// `backup.json` alone. Every board full of choices with the longest words
  /// in both languages takes under 7 MiB.
  static const maxJsonBytes = 8 * 1024 * 1024;

  /// A version 1 or 2 file, far above any that was ever written.
  static const _maxEarlierBytes = 64 * 1024;

  /// The objects and lists in one JSON file, far above the 17,000 or so of
  /// the largest backup.
  static const _maxJsonParts = 100000;

  /// How deep those are inside one another. The words of a choice in the
  /// innermost folder are 17 deep.
  static const _maxJsonDepth = 32;

  static const fileExtension = 'zip';
  static const mediaType = 'application/zip';

  /// What an import offers to open: this version's files and the earlier ones.
  static const importExtensions = [fileExtension, 'json'];

  static const _jsonName = 'backup.json';

  /// A sensible file name that names no person or device.
  static String fileNameFor(DateTime date) {
    String two(int value) => value.toString().padLeft(2, '0');
    return 'carebridge-backup-${date.year}-${two(date.month)}-'
        '${two(date.day)}.$fileExtension';
  }

  /// The whole file. The same backup always makes the same bytes.
  ///
  /// Never makes a file that [decode] would refuse. Throws a
  /// [BackupException] when the file would be too large, an [ArgumentError]
  /// when there are no boards or [Backup.media] is not exactly what they use,
  /// and the same as reading them would when a board or setting is not valid.
  static Uint8List encode(Backup backup) {
    final library = backup.library;
    if (library == null) {
      throw ArgumentError.value(backup, 'backup', 'has no boards');
    }
    library.validate();
    final settings = PreferencesJson.encode(backup.preferences);
    PreferencesJson.decode(settings);
    final document = {
      'format': formatId,
      'schemaVersion': schemaVersion,
      'settings': settings,
      'library': BoardJson.encodeLibrary(library),
    };
    final json = utf8.encode(
      '${const JsonEncoder.withIndent('  ').convert(document)}\n',
    );
    _checkSize(json.length, maxJsonBytes);
    final files = {_jsonName: json};
    final used = _mediaOf(library);
    for (final ref in used) {
      final content = backup.media[ref];
      if (content == null || !ref.matches(content)) {
        throw ArgumentError.value(backup, 'backup', 'lacks ${ref.name}');
      }
      files[_nameOf(ref)] = content;
    }
    if (backup.media.length > used.length) {
      throw ArgumentError.value(backup, 'backup', 'has media no board uses');
    }
    final file = BytesBuilder(copy: false);
    _zip(files).forEach(file.add);
    _checkSize(file.length, maxBytes);
    return file.takeBytes();
  }

  /// Reads a whole file and returns the backup only if every part of it is
  /// valid. Throws [BackupException] otherwise; nothing is applied here.
  ///
  /// The media are views of [bytes], so nothing large is copied.
  static Backup decode(Uint8List bytes) {
    _checkSize(bytes.length, maxBytes);
    try {
      return String.fromCharCodes(bytes.take(4)) == 'PK\x03\x04'
          ? _decodeZip(bytes)
          : _decodeEarlier(bytes);
    } on FormatException catch (error) {
      throw BackupException(BackupProblem.invalidContent, error.message);
    } on BoardException catch (error) {
      throw BackupException(BackupProblem.invalidContent, error.detail);
    }
  }

  static Backup _decodeZip(Uint8List bytes) {
    final zip = _ZipReader(bytes);
    // Many kinds of files are ZIPs. The first name in it says whose it is.
    if (zip.nextName != _jsonName) {
      throw BackupException(
        BackupProblem.notBackup,
        'a ZIP starting with "${zip.nextName}"',
      );
    }
    final backup = _open(zip.read(_jsonName), maxJsonBytes);
    if (backup.read<int>('schemaVersion') != schemaVersion) {
      throw const FormatException('an earlier version was never a ZIP');
    }
    final preferences = PreferencesJson.decode(backup.raw('settings'));
    final library = BoardJson.decodeLibrary(backup.raw('library'));
    backup.finish();
    final media = <MediaRef, Uint8List>{};
    for (final ref in _mediaOf(library)) {
      final content = zip.read(_nameOf(ref));
      if (!ref.matches(content)) {
        throw FormatException('${ref.name} is another file');
      }
      media[ref] = content;
    }
    zip.finish();
    return Backup(preferences: preferences, library: library, media: media);
  }

  /// Reads version 1 and 2 files.
  static Backup _decodeEarlier(Uint8List bytes) {
    final backup = _open(bytes, _maxEarlierBytes);
    final settings = backup.object('settings');
    // A setting left out means the standard default, never "keep the current
    // value", so the result of an import never depends on the device.
    final highContrast =
        settings.readOptional<bool>('highContrast') ??
        Preferences.standard.display.highContrast;
    settings.finish();
    final library = switch (backup.read<int>('schemaVersion')) {
      1 => null,
      2 => _earlierLibrary(backup.object('board')),
      _ => throw const FormatException('this version is always a ZIP'),
    };
    backup.finish();
    return Backup(
      preferences: Preferences(
        display: DisplayPreferences(highContrast: highContrast),
      ),
      library: library,
      hasAllPreferences: false,
    );
  }

  /// The single board of a version 2 file, as the only board.
  static BoardLibrary _earlierLibrary(StrictJsonObject board) {
    final choices = LegacyBoard.decodeChoices(board.raw('choices'));
    board.finish();
    final original = ReadyMadeBoards.originalLibrary();
    return original.withBoard(original.active.copyWith(choices: choices));
  }

  /// Reads what is the same in every version: that this is a CareBridge
  /// backup, and which version.
  static StrictJsonObject _open(Uint8List bytes, int maxLength) {
    _checkSize(bytes.length, maxLength);
    final ({int fields, int parts, int depth}) size;
    final Object? json;
    try {
      // This also drops the byte order mark some editors start a file with.
      final text = utf8.decode(bytes);
      size = _measure(text);
      // Checked before parsing, which takes up to a hundred times the memory
      // of the text when it is all brackets.
      if (size.parts > _maxJsonParts) {
        throw const FormatException('more objects and lists than any backup');
      }
      json = jsonDecode(text);
    } on FormatException catch (error) {
      throw BackupException(BackupProblem.notBackup, error.message);
    }
    if (json is! Map<String, Object?> || json['format'] != formatId) {
      throw const BackupException(
        BackupProblem.notBackup,
        'missing "format": "$formatId"',
      );
    }
    final backup = StrictJsonObject(json, 'backup')..raw('format');
    // Checked before everything else: a newer backup may hold things this
    // version does not know, and should say so rather than look damaged.
    final version = backup.read<int>('schemaVersion');
    if (version > schemaVersion) {
      throw BackupException(
        BackupProblem.newerVersion,
        'version $version is newer than $schemaVersion',
      );
    }
    if (version < 1) throw const FormatException('there is no version below 1');
    // Even describing what is wrong with a value fails when it is thousands
    // of lists inside one another.
    if (size.depth > _maxJsonDepth) {
      throw const FormatException('nested deeper than any backup');
    }
    // Of two fields with the same name, jsonDecode silently keeps the last.
    if (size.fields != _countFields(json)) {
      throw const FormatException('a field appears more than once');
    }
    return backup;
  }

  /// Counts the fields and the objects and lists of [json], which may not be
  /// valid, without parsing it.
  static ({int fields, int parts, int depth}) _measure(String json) {
    var fields = 0;
    var parts = 0;
    var depth = 0;
    var deepest = 0;
    var isQuoted = false;
    for (var i = 0; i < json.length; i++) {
      final character = json[i];
      if (character == '"') {
        isQuoted = !isQuoted;
      } else if (isQuoted) {
        // The character after a backslash, such as a quote, is only text.
        if (character == r'\') i++;
      } else if (character == ':') {
        fields++;
      } else if (character == '{' || character == '[') {
        parts++;
        deepest = max(deepest, ++depth);
      } else if (character == '}' || character == ']') {
        depth--;
      }
    }
    return (fields: fields, parts: parts, depth: deepest);
  }

  /// The fields of every object in [json], however deep.
  static int _countFields(Object? json) {
    var count = 0;
    final unread = [json];
    while (unread.isNotEmpty) {
      switch (unread.removeLast()) {
        case final Map<String, Object?> object:
          count += object.length;
          unread.addAll(object.values);
        case final List<Object?> list:
          unread.addAll(list);
      }
    }
    return count;
  }

  static void _checkSize(int length, int maxLength) {
    if (length > maxLength) {
      throw BackupException(
        BackupProblem.tooLarge,
        '$length bytes exceeds the limit of $maxLength',
      );
    }
  }

  /// The photographs and recordings in the order they are in the file.
  static List<MediaRef> _mediaOf(BoardLibrary library) =>
      library.media.toList()..sort((a, b) => a.name.compareTo(b.name));

  static String _nameOf(MediaRef ref) => 'media/${ref.name}';
}

// The ZIP itself. The one in package:archive is made to open whatever it can:
// it passes over repeated names, data around the ZIP, and headers that
// disagree, and what it writes depends on the time zone.

/// A ZIP of [files], uncompressed and in order, as the parts to join. What
/// could differ between devices, such as dates, is always the same.
Iterable<Uint8List> _zip(Map<String, Uint8List> files) sync* {
  final directory = BytesBuilder();
  var position = 0;
  for (final MapEntry(key: name, value: content) in files.entries) {
    final description = [
      10, // Any program that reads ZIP 1.0 can read this.
      0, // Not encrypted, and the sizes come before the content.
      0, // Not compressed.
      ...[0, 0x21], // Midnight on 1 January 1980, the first date there is.
      ..._long(getCrc32(content)),
      ..._long(content.length), // The size in the ZIP
      ..._long(content.length), // and when taken out of it.
      name.length,
      0, // No extra fields.
    ];
    final header = _zipHeader([..._long(0x04034B50), ...description], name);
    directory.add(
      _zipHeader([
        ..._long(0x02014B50),
        10,
        ...description,
        ...[0, 0, 0, 0, 0], // No comment, one disk, and an ordinary file.
        ..._long(position),
      ], name),
    );
    yield header;
    yield content;
    position += header.length + content.length;
  }
  final directoryLength = directory.length;
  yield directory.takeBytes();
  yield _zipHeader([
    ..._long(0x06054B50),
    ...[0, 0], // One disk.
    files.length,
    files.length,
    ..._long(directoryLength),
    ..._long(position),
    0, // No comment.
  ]);
}

/// Numbers of two bytes each, the lower byte first, and a name.
Uint8List _zipHeader(List<int> numbers, [String name = '']) =>
    Uint8List.fromList([
      for (final number in numbers) ...[number & 0xFF, number >> 8],
      ...ascii.encode(name),
    ]);

/// A number of four bytes as two of two bytes.
List<int> _long(int number) => [number & 0xFFFF, number >> 16];

/// Takes the files out of a ZIP one after another. What the ZIP says about
/// itself is never trusted: sizes are checked before anything is read, and in
/// the end the ZIP must be, byte for byte, what [_zip] makes of the files that
/// were expected in it. Nothing else can hide in it that way.
class _ZipReader {
  _ZipReader(this._bytes);
  final Uint8List _bytes;
  final _files = <String, Uint8List>{};
  int _position = 0;

  static const _headerLength = 30;

  ByteData get _header => ByteData.sublistView(_part(0, _headerLength));

  /// What the next file is called.
  String get nextName =>
      latin1.decode(_part(_headerLength, _header.getUint16(26, Endian.little)));

  /// The content of the next file, which must be called [name].
  Uint8List read(String name) {
    if (nextName != name) throw FormatException('"$name" is not in its place');
    final header = _header;
    if (header.getUint16(8, Endian.little) != 0) {
      throw FormatException('"$name" is compressed');
    }
    final start =
        _headerLength + name.length + header.getUint16(28, Endian.little);
    final content = _part(start, header.getUint32(18, Endian.little));
    if (getCrc32(content) != header.getUint32(14, Endian.little)) {
      throw FormatException('"$name" is damaged');
    }
    _position += start + content.length;
    return _files[name] = content;
  }

  /// Checks everything that has not been read.
  void finish() {
    _position = 0;
    for (final part in _zip(_files)) {
      if (!listEquals(_part(0, part.length), part)) {
        throw const FormatException('the ZIP is not as CareBridge writes it');
      }
      _position += part.length;
    }
    if (_position != _bytes.length) {
      throw const FormatException('something follows the ZIP');
    }
  }

  /// [length] bytes from [start], counted from the next file's header.
  Uint8List _part(int start, int length) {
    final from = _position + start;
    if (from + length > _bytes.length) {
      throw const FormatException('the ZIP is cut off');
    }
    return Uint8List.sublistView(_bytes, from, from + length);
  }
}
