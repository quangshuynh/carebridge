import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:archive/archive.dart' show ZipDecoder, getCrc32;
import 'package:carebridge/domain/backup/backup.dart';
import 'package:carebridge/domain/backup/backup_format.dart';
import 'package:carebridge/domain/board/board_choice.dart';
import 'package:carebridge/domain/board/board_language.dart';
import 'package:carebridge/domain/board/board_library.dart';
import 'package:carebridge/domain/board/board_problem.dart';
import 'package:carebridge/domain/board/board_text.dart';
import 'package:carebridge/domain/board/media_ref.dart';
import 'package:carebridge/domain/preferences/preferences.dart';
import 'package:carebridge/domain/vocabulary/ready_made_boards.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/sample_boards.dart';

/// Everything a backup can hold, with every setting changed from its default.
final fullBackup = Backup(
  preferences: Preferences(
    display: const DisplayPreferences(
      highContrast: true,
      darkBackground: true,
      cardColors: false,
      wordSize: WordSize.large,
      pictureSize: PictureSize.small,
      cardContent: CardContent.pictures,
      showsMessage: false,
      reducesMotion: true,
    ),
    sound:
        const SoundPreferences(
              speaks: false,
              volume: SpeechVolume.medium,
              pace: SpeechPace.slower,
              vibrates: false,
            )
            .withVoice(
              BoardLanguage.english,
              const DeviceVoice(name: 'Sample', localeTag: 'en-US'),
            )
            .withVoice(
              BoardLanguage.vietnamese,
              const DeviceVoice(name: 'Giọng mẫu', localeTag: 'vi-VN'),
            ),
    touch: const TouchPreferences(
      hold: HoldTime.medium,
      repeatPause: RepeatPause.two,
    ),
    menuLanguage: MenuLanguage.vietnamese,
  ),
  library: fullLibrary(),
  media: {samplePhoto: samplePhotoBytes, sampleRecording: sampleRecordingBytes},
);

/// Small enough to damage in every possible place.
final smallBackup = Backup(
  preferences: Preferences.standard,
  library: libraryOf([
    englishChoice('swim', picture: PhotoPicture(samplePhoto)),
  ]),
  media: {samplePhoto: samplePhotoBytes},
);

void expectSame(Backup actual, Backup expected) {
  expect(actual.preferences, expected.preferences);
  expect(actual.library, expected.library);
  expect(actual.media, expected.media);
  expect(actual.hasAllPreferences, expected.hasAllPreferences);
}

/// As many choices as fit, as deep as they go, with the longest words made of
/// [letter].
BoardLibrary fullestLibrary(String letter) {
  var number = 0;
  BoardChoice choice([List<BoardChoice>? inside]) => BoardChoice(
    id: '${number++}'.padLeft(BoardLimits.maxIdLength, '0'),
    words: {
      for (final language in BoardLanguage.values)
        language: ChoiceWords(
          label: letter * BoardLimits.maxLabelLength,
          phrase: letter * BoardLimits.maxPhraseLength,
          recording: sampleRecording,
        ),
    },
    picture: PhotoPicture(samplePhoto),
    colorId: 'orange',
    folder: inside == null ? null : ChoiceFolder(choices: inside),
  );
  List<BoardChoice> choices(int count) => List.generate(count, (_) => choice());
  return BoardLibrary(
    activeId: 'board-1',
    boards: [
      for (var board = 1; board <= BoardLimits.maxBoards; board++)
        boardOf(
          [
            // Folders in folders in folders, with a full page in the last.
            for (var i = 0; i < 7; i++)
              choice([
                choice([choice(choices(BoardLimits.maxChoicesInPlace))]),
              ]),
            ...choices(7),
          ],
          id: 'board-$board',
          name: letter * BoardLimits.maxBoardNameLength,
          quickAnswers: choices(BoardLimits.maxQuickAnswers),
        ),
    ],
  );
}

/// [value] in [length] bytes, the lowest first, as a ZIP has its numbers.
List<int> number(int value, int length) => [
  for (var i = 0; i < length; i++) value >> (8 * i) & 0xFF,
];

/// A file in a ZIP put together by hand, so that a test can get any part of
/// it wrong.
class ZipEntry {
  ZipEntry(
    this.name,
    List<int> content, {
    this.flags = 0,
    this.method = 0,
    this.date = 0x00210000,
    this.extra = const [],
    this.attributes = 0,
    int? crc,
    int? packedSize,
    int? size,
  }) : content = Uint8List.fromList(content),
       crc = crc ?? getCrc32(Uint8List.fromList(content)),
       packedSize = packedSize ?? content.length,
       size = size ?? content.length;

  /// The same file the way most programs put it in a ZIP.
  ZipEntry get compressed => ZipEntry(
    name,
    ZLibEncoder(raw: true).convert(content),
    method: 8,
    crc: crc,
    size: size,
  );

  /// The same file with its checksum and sizes after it instead of before,
  /// which is how a program writes a ZIP without looking ahead.
  ZipEntry get streamed => ZipEntry(
    name,
    [
      ...content,
      ...number(0x08074B50, 4),
      ...number(crc, 4),
      ...number(packedSize, 4),
      ...number(size, 4),
    ],
    flags: 8,
    method: method,
    crc: 0,
    packedSize: 0,
    size: 0,
  );

  final String name;
  final Uint8List content;
  final int flags;
  final int method;
  final int date;
  final List<int> extra;
  final int attributes;
  final int crc;
  final int packedSize;
  final int size;
}

/// [directory] is what the ZIP says is in it, when that is not the truth.
Uint8List zip(
  List<ZipEntry> files, {
  List<ZipEntry>? directory,
  String comment = '',
}) {
  List<int> describe(ZipEntry file) => [
    ...number(10, 2),
    ...number(file.flags, 2),
    ...number(file.method, 2),
    ...number(file.date, 4),
    ...number(file.crc, 4),
    ...number(file.packedSize, 4),
    ...number(file.size, 4),
    ...number(utf8.encode(file.name).length, 2),
    ...number(file.extra.length, 2),
  ];
  final contents = BytesBuilder();
  final entries = BytesBuilder();
  for (final (index, file) in files.indexed) {
    final listed = (directory ?? files)[index];
    entries.add([
      ...number(0x02014B50, 4),
      ...number(10, 2),
      ...describe(listed),
      ...number(0, 6),
      ...number(listed.attributes, 4),
      ...number(contents.length, 4),
      ...utf8.encode(listed.name),
      ...listed.extra,
    ]);
    contents
      ..add([
        ...number(0x04034B50, 4),
        ...describe(file),
        ...utf8.encode(file.name),
        ...file.extra,
      ])
      ..add(file.content);
  }
  final end = [
    ...number(0x06054B50, 4),
    ...number(0, 4),
    ...number(files.length, 2),
    ...number(files.length, 2),
    ...number(entries.length, 4),
    ...number(contents.length, 4),
    ...number(comment.length, 2),
    ...utf8.encode(comment),
  ];
  return (contents
        ..add(entries.takeBytes())
        ..add(end))
      .takeBytes();
}

/// The `backup.json` of [backup].
String jsonOf(Backup backup) => utf8.decode(
  ZipDecoder().decodeBytes(BackupFormat.encode(backup)).first.content,
);

// The files in [fullBackup].
final json = ZipEntry('backup.json', utf8.encode(jsonOf(fullBackup)));
final recording = ZipEntry(
  'media/${sampleRecording.name}',
  sampleRecordingBytes,
);
final photo = ZipEntry('media/${samplePhoto.name}', samplePhotoBytes);

/// [fullBackup] with another `backup.json`.
Uint8List zipWithJson(String text) =>
    zip([ZipEntry('backup.json', utf8.encode(text)), recording, photo]);

/// [fullBackup] with one thing changed in its `backup.json`.
Uint8List zipWith(void Function(Map<String, dynamic> json) change) {
  final changed = jsonDecode(jsonOf(fullBackup)) as Map<String, dynamic>;
  change(changed);
  return zipWithJson(jsonEncode(changed));
}

/// A version 1 or 2 file.
Uint8List earlier(Object version, {String settings = '{}', String more = ''}) =>
    utf8.encode(
      '{"format": "carebridge.board-backup", "schemaVersion": $version, '
      '"settings": $settings$more}',
    );

const food =
    '{"id": "food", "label": "Food", "phrase": "Food.", "icon": "food", '
    '"color": "orange", "visible": true}';

Uint8List earlierBoard(String choices) =>
    earlier(2, more: ', "board": {"choices": $choices}');

Matcher throwsProblem(BackupProblem problem) => throwsA(
  isA<BackupException>().having((error) => error.problem, 'problem', problem),
);

/// One test for each of [files], all refused because of [problem].
void refuses(BackupProblem problem, Map<String, Uint8List> files) =>
    files.forEach((what, bytes) {
      test(what, () {
        expect(() => BackupFormat.decode(bytes), throwsProblem(problem));
      });
    });

/// [bytes] followed by as many spaces as it takes to be [length] long.
Uint8List padded(Uint8List bytes, int length) => Uint8List(length)
  ..fillRange(0, length, 0x20)
  ..setAll(0, bytes);

/// Null when [bytes] are refused. They must never cause any other error.
Backup? readOrRefuse(Uint8List bytes) {
  try {
    return BackupFormat.decode(bytes);
  } on BackupException {
    return null;
  }
}

/// [bytes] with one byte changed, for every byte and in a few ways each.
Iterable<(int, Uint8List)> withOneByteChanged(Uint8List bytes) sync* {
  for (var i = 0; i < bytes.length; i++) {
    for (final change in [0x01, 0x20, 0x80, 0xFF]) {
      yield (i, Uint8List.fromList(bytes)..[i] ^= change);
    }
  }
}

void main() {
  group('a backup saved with', () {
    Uint8List fixture(String name) =>
        File('test/fixtures/backups/$name').readAsBytesSync();

    test('version 1 is still read, as settings alone', () {
      expectSame(
        BackupFormat.decode(fixture('version-1.json')),
        const Backup(
          preferences: Preferences(
            display: DisplayPreferences(highContrast: true),
          ),
          library: null,
          hasAllPreferences: false,
        ),
      );
    });

    test('version 2 is still read, with its choices on one board', () {
      BoardChoice choice(
        String id,
        String label,
        String phrase,
        String iconId,
        String colorId, {
        bool isVisible = true,
      }) => englishChoice(
        id,
        label: label,
        phrase: phrase,
        picture: IconPicture(iconId),
        colorId: colorId,
        isVisible: isVisible,
      );
      final board = ReadyMadeBoards.originalLibrary().active.copyWith(
        choices: [
          choice('help', 'Help', 'I need help.', 'hand', 'red'),
          choice('food', 'Snack', 'I would like a snack.', 'cookie', 'yellow'),
          choice(
            'custom-1',
            'Café "latte"',
            r'A warm drink, s’il vous plaît \ 😀',
            'drink',
            'pink',
          ),
          choice('drink', 'Drink', 'I would like a drink.', 'drink', 'blue'),
          choice(
            'drive',
            'Drive',
            'I want to go for a drive.',
            'car',
            'green',
            isVisible: false,
          ),
          choice('rest', 'Rest', 'I need to rest.', 'bed', 'purple'),
          choice('finished', 'Finished', 'I am finished.', 'flag', 'gray'),
          choice(
            'custom-2',
            'Nghe nhạc',
            'Con muốn nghe nhạc.',
            'music',
            'teal',
            isVisible: false,
          ),
        ],
      );
      expectSame(
        BackupFormat.decode(fixture('version-2.json')),
        Backup(
          preferences: const Preferences(
            display: DisplayPreferences(highContrast: true),
          ),
          library: BoardLibrary(boards: [board], activeId: board.id),
          hasAllPreferences: false,
        ),
      );
    });

    test('version 3 is read, and written the same way again', () {
      final bytes = fixture('version-3.zip');
      expectSame(BackupFormat.decode(bytes), fullBackup);
      expect(BackupFormat.encode(fullBackup), bytes);
    });
  });

  group('exporting and importing', () {
    test('brings everything back once, however often it is done', () {
      var backup = fullBackup;
      for (var i = 0; i < 3; i++) {
        backup = BackupFormat.decode(BackupFormat.encode(backup));
        expectSame(backup, fullBackup);
      }
    });

    test('works on bytes that are part of something larger', () {
      final larger = [1, 2, 3, ...BackupFormat.encode(fullBackup)];
      expectSame(
        BackupFormat.decode(
          Uint8List.sublistView(Uint8List.fromList(larger), 3),
        ),
        fullBackup,
      );
    });

    test('works where the end of a longer file is still there', () {
      // Some places to save write over a file without cutting it off.
      final longer = BackupFormat.encode(fullBackup);
      final bytes = BackupFormat.encode(smallBackup);
      expect(longer.length, greaterThan(bytes.length));
      expectSame(
        BackupFormat.decode(Uint8List.fromList(longer)..setAll(0, bytes)),
        smallBackup,
      );
    });

    test('works away from the main isolate', () async {
      final backup = fullBackup;
      final bytes = await Isolate.run(() => BackupFormat.encode(backup));
      expectSame(await Isolate.run(() => BackupFormat.decode(bytes)), backup);
      await expectLater(
        Isolate.run(() => BackupFormat.decode(Uint8List(0))),
        throwsProblem(BackupProblem.notBackup),
      );
    });

    test('takes over only the settings the file knows', () {
      final current = fullBackup.preferences;
      expect(smallBackup.preferencesOver(current), Preferences.standard);
      expect(
        BackupFormat.decode(earlier(1)).preferencesOver(current),
        current.copyWith(
          display: current.display.copyWith(highContrast: false),
        ),
      );
    });

    test('has room for the fullest boards with the longest words', () {
      // A letter that takes three characters when typed with separate marks.
      final backup = Backup(
        preferences: fullBackup.preferences,
        library: fullestLibrary('e\u0323\u0302'),
        media: fullBackup.media,
      );
      expect(backup.library!.boards, hasLength(12));
      expect(backup.library!.boards.first.everyChoice, hasLength(200));
      final bytes = BackupFormat.encode(backup);
      expect(bytes.length, lessThan(7 * 1024 * 1024));
      expectSame(BackupFormat.decode(bytes), backup);
    });
  });

  group('the file', () {
    test('is a ZIP any program can open', () {
      final archive = ZipDecoder().decodeBytes(
        BackupFormat.encode(fullBackup),
        verify: true,
      );
      expect(archive.map((file) => file.name), [
        'backup.json',
        'media/${sampleRecording.name}',
        'media/${samplePhoto.name}',
      ]);
      expect(archive.map((file) => file.content).skip(1), [
        sampleRecordingBytes,
        samplePhotoBytes,
      ]);
      final text = utf8.decode(archive.first.content);
      expect((jsonDecode(text) as Map).keys, [
        'format',
        'schemaVersion',
        'settings',
        'library',
      ]);
      expect(text, startsWith('{\n  "format": "carebridge.board-backup",\n'));
      expect(text, endsWith('\n}\n'));
    });

    test('is the same when it is put together by hand', () {
      // So a ZIP made by hand below is refused only for what is wrong with it.
      expect(zip([json, recording, photo]), BackupFormat.encode(fullBackup));
    });

    test('stores a photo once, however many choices show it', () {
      final bytes = BackupFormat.encode(
        Backup(
          preferences: Preferences.standard,
          library: libraryOf([
            englishChoice('swim', picture: PhotoPicture(samplePhoto)),
            englishChoice('beach', picture: PhotoPicture(samplePhoto)),
          ]),
          media: {samplePhoto: samplePhotoBytes},
        ),
      );
      expect(ZipDecoder().decodeBytes(bytes), hasLength(2));
    });

    test('has a name that names no person or device', () {
      expect(
        BackupFormat.fileNameFor(DateTime(2026, 3, 7, 13, 45)),
        'carebridge-backup-2026-03-07.zip',
      );
    });
  });

  group('refuses to make a file', () {
    Uint8List encode({
      Preferences preferences = Preferences.standard,
      BoardLibrary? library,
      Map<MediaRef, Uint8List> media = const {},
    }) => BackupFormat.encode(
      Backup(preferences: preferences, library: library, media: media),
    );

    test('without boards', () {
      expect(encode, throwsArgumentError);
    });

    test('with a photo that is missing, damaged, or not used', () {
      final library = smallBackup.library;
      for (final media in [
        <MediaRef, Uint8List>{},
        {samplePhoto: sampleRecordingBytes},
        {samplePhoto: samplePhotoBytes, sampleRecording: sampleRecordingBytes},
      ]) {
        expect(
          () => encode(library: library, media: media),
          throwsArgumentError,
        );
      }
    });

    test('that could not be imported', () {
      expect(
        () => encode(
          library: libraryOf([englishChoice('food'), englishChoice('food')]),
        ),
        throwsA(isA<BoardException>()),
      );
      expect(
        () => encode(
          library: libraryOf([englishChoice('food')]),
          preferences: Preferences(
            sound: const SoundPreferences().withVoice(
              BoardLanguage.english,
              const DeviceVoice(name: '', localeTag: 'en-US'),
            ),
          ),
        ),
        throwsFormatException,
      );
    });

    test('that would be too large', () {
      // An emoji with a skin tone takes eight bytes.
      expect(
        () => encode(library: fullestLibrary('👍🏽')),
        throwsProblem(BackupProblem.tooLarge),
      );
      final large = Uint8List(BackupFormat.maxBytes);
      final ref = MediaRef.of(MediaKind.photo, large);
      expect(
        () => encode(
          library: libraryOf([
            englishChoice('swim', picture: PhotoPicture(ref)),
          ]),
          media: {ref: large},
        ),
        throwsProblem(BackupProblem.tooLarge),
      );
    });
  });

  group('an earlier file', () {
    Backup read(String text) => BackupFormat.decode(utf8.encode(text));

    test('may leave a setting out, which then has its default', () {
      final backup = BackupFormat.decode(earlier(1));
      expect(backup.preferences, Preferences.standard);
    });

    test('may have its fields in any order', () {
      final backup = read(
        '{"settings":{"highContrast":true},"schemaVersion":1,'
        '"format":"carebridge.board-backup"}',
      );
      expect(backup.preferences.display.highContrast, isTrue);
    });

    test('may have been opened and saved on a computer', () {
      final text = utf8.decode(earlierBoard('[\n$food\n]'));
      final backup = read('\uFEFF${text.replaceAll('\n', '\r\n')}\r\n');
      expect(backup.library!.active.choices.single.id, 'food');
    });

    test('may have any text in its words', () {
      const phrase = r'"id": "{[\", "id": "\\:]} é 😀';
      final backup = BackupFormat.decode(
        earlierBoard('[${food.replaceFirst('"Food."', jsonEncode(phrase))}]'),
      );
      expect(
        backup.library!.active.choices.single.words[BoardLanguage.english],
        const ChoiceWords(label: 'Food', phrase: phrase),
      );
    });

    test('may not be larger than it ever was', () {
      const limit = 64 * 1024;
      final file = earlierBoard('[$food]');
      expect(BackupFormat.decode(padded(file, limit)).library, isNotNull);
      expect(
        () => BackupFormat.decode(padded(file, limit + 1)),
        throwsProblem(BackupProblem.tooLarge),
      );
    });

    test('is not looked into when it is nested deeper than any backup', () {
      Matcher refusedAs(String why) => throwsA(
        isA<BackupException>().having((e) => e.detail, 'detail', contains(why)),
      );
      final deep = '${'[0, ' * 40}0${']' * 40}';
      final wide = '[${'[0], ' * 40}0]';
      expect(
        () => BackupFormat.decode(earlier(1, settings: '{"x": $deep}')),
        refusedAs('nested deeper'),
      );
      expect(
        () => BackupFormat.decode(earlier(1, settings: '{"x": $wide}')),
        refusedAs('settings'),
        reason: 'lists beside each other are not deep',
      );
    });

    group('is refused with', () {
      refuses(BackupProblem.invalidContent, {
        'no version': utf8.encode(
          '{"format": "carebridge.board-backup", "settings": {}}',
        ),
        'version 0': earlier(0),
        'a negative version': earlier(-1),
        'a fractional version': earlier(1.5),
        'a version written as text': earlier('"1"'),
        'a version that was always a ZIP': earlier(3),
        'no settings': utf8.encode(
          '{"format": "carebridge.board-backup", "schemaVersion": 1}',
        ),
        'settings that are a list': earlier(1, settings: '[]'),
        'settings that are null': earlier(1, settings: 'null'),
        'high contrast as text': earlier(
          1,
          settings: '{"highContrast": "true"}',
        ),
        'high contrast as a number': earlier(
          1,
          settings: '{"highContrast": 1}',
        ),
        'high contrast as null': earlier(1, settings: '{"highContrast": null}'),
        'an unknown setting': earlier(1, settings: '{"fontScale": 2}'),
        'an unknown setting in another script': earlier(
          1,
          settings: '{"名前": "écoute 👋", "highContrast": true}',
        ),
        'an unknown field': earlier(1, more: ', "note": "hello"'),
        'a repeated setting': earlier(
          1,
          settings: '{"highContrast": false, "highContrast": true}',
        ),
        'a repeated field': earlier(1, more: ', "schemaVersion": 1'),
        'a repeated field written with escapes': earlier(
          1,
          settings: r'{"highContrast": false, "high\u0043ontrast": true}',
        ),
        'a path': earlier(1, settings: '{"image": "/sdcard/DCIM/photo.jpg"}'),
        'a Windows path': earlier(
          1,
          settings: r'{"image": "C:\\Users\\me\\a.png"}',
        ),
        'a URL': earlier(1, settings: '{"sound": "https://example.com/a.mp3"}'),
        'a file URL': earlier(1, more: ', "import": "file:///etc/passwd"'),
        'code': earlier(
          1,
          settings: '{"highContrast": true, "onLoad": "Function(\'x\')()"}',
        ),
        'a history of choices': earlier(
          1,
          more: ', "events": [{"choiceId": "help"}]',
        ),
        'lists nested thousands deep': earlier(
          1,
          settings: '{"x": ${'[' * 30000}${']' * 30000}}',
        ),
        'a board in version 1': earlier(
          1,
          more: ', "board": {"choices": [$food]}',
        ),
        'no board in version 2': earlier(2),
        'a board that is a list': earlier(2, more: ', "board": []'),
        'an unknown field on the board': earlier(
          2,
          more: ', "board": {"choices": [$food], "images": []}',
        ),
        'the same choice twice': earlierBoard('[$food, $food]'),
        'a repeated field on a choice': earlierBoard(
          '[${food.replaceFirst('{', '{"id": "food2", ')}]',
        ),
        'a path to a picture': earlierBoard(
          '[${food.replaceFirst('"icon": "food"', '"icon": "/sdcard/a.jpg"')}]',
        ),
        'no label': earlierBoard('[${food.replaceFirst('"Food"', '""')}]'),
        'no choices': earlierBoard('[]'),
        'only hidden choices': earlierBoard(
          '[${food.replaceFirst('true', 'false')}]',
        ),
        'too many choices': earlierBoard(
          '[${[for (var i = 0; i < 25; i++) food.replaceFirst('"food"', '"c$i"')].join(', ')}]',
        ),
      });
    });
  });

  group('is not a backup:', () {
    refuses(BackupProblem.notBackup, {
      'an empty file': utf8.encode(''),
      'whitespace': utf8.encode('   \n'),
      'bytes that are not text': Uint8List.fromList([0x7B, 0xFF, 0xFE, 0x7D]),
      'a script': utf8.encode('<script>alert(1)</script>'),
      'JSON that is cut off': utf8.encode(
        '{"format": "carebridge.board-backup", ',
      ),
      'JSON with a comma too many': earlier(
        1,
        settings: '{"highContrast": true,}',
      ),
      'a JSON list': utf8.encode('[1, 2, 3]'),
      'a JSON text': utf8.encode('"carebridge.board-backup"'),
      'a JSON null': utf8.encode('null'),
      'the JSON of another app': utf8.encode('{"name": "something else"}'),
      'JSON without a format': utf8.encode(
        '{"schemaVersion": 1, "settings": {}}',
      ),
      'JSON with a different format': utf8.encode(
        '{"format": "carebridge.board-backup-x", "schemaVersion": 1, '
        '"settings": {}}',
      ),
      'JSON with a look-alike format': utf8.encode(
        '{"format": "carebridge.board\u2010backup", "schemaVersion": 1, '
        '"settings": {}}',
      ),
      'an empty ZIP': zip([]),
      'a document, which is a ZIP too': zip([
        ZipEntry('[Content_Types].xml', utf8.encode('<Types/>')).compressed,
      ]),
      'a ZIP with something before it': Uint8List.fromList([
        ...utf8.encode('MZ'),
        ...zip([json, recording, photo]),
      ]),
      'a ZIP without backup.json': zip([recording, photo]),
      'a ZIP that does not start with backup.json': zip([
        recording,
        json,
        photo,
      ]),
      'a ZIP with backup.json in a folder': zip([
        ZipEntry('backup/backup.json', json.content),
      ]),
      'a ZIP with the backup.json of another app': zipWithJson(
        '{"name": "something else"}',
      ),
      'a ZIP with a different format': zipWith(
        (json) => json['format'] = 'carebridge.board-backup-x',
      ),
      'a ZIP with an empty backup.json': zipWithJson(''),
      'a ZIP with a backup.json that is not text': zip([
        ZipEntry('backup.json', [0x7B, 0xFF, 0xFE, 0x7D]),
      ]),
      // Refused before it is parsed, which would take 80 times its size.
      'a ZIP with millions of empty objects': zipWithJson(
        '{"format": "carebridge.board-backup", "schemaVersion": 3, '
        '"x": [${'{},' * 2700000}{}]}',
      ),
    });
  });

  group('is from a newer CareBridge:', () {
    refuses(BackupProblem.newerVersion, {
      'JSON': earlier(4),
      'JSON with unknown fields': utf8.encode(
        '{"format": "carebridge.board-backup", "schemaVersion": 99, '
        '"people": []}',
      ),
      'a ZIP': zipWith((json) => json['schemaVersion'] = 4),
      'a ZIP that is different in every other way': zip([
        ZipEntry(
          'backup.json',
          utf8.encode(
            '{"format": "carebridge.board-backup", "schemaVersion": 99, '
            '"people": []}',
          ),
          flags: 0x800,
          date: 0x5C676A00,
          extra: [1, 0, 1, 0, 9],
        ),
        ZipEntry('people/1.json', utf8.encode('{}')).compressed,
      ], comment: 'hello'),
    });
  });

  group('is too large:', () {
    test('a file over the limit, before anything in it is read', () {
      final file = padded(
        BackupFormat.encode(smallBackup),
        BackupFormat.maxBytes + 1,
      );
      expect(
        () => BackupFormat.decode(file),
        throwsProblem(BackupProblem.tooLarge),
      );
      expectSame(
        BackupFormat.decode(Uint8List.sublistView(file, 0, file.length - 1)),
        smallBackup,
      );
    });

    test('a backup.json over its limit', () {
      Uint8List zipOf(int length) => zip([
        ZipEntry('backup.json', padded(json.content, length)),
        recording,
        photo,
      ]);
      expect(
        () => BackupFormat.decode(zipOf(BackupFormat.maxJsonBytes + 1)),
        throwsProblem(BackupProblem.tooLarge),
      );
      expectSame(
        BackupFormat.decode(zipOf(BackupFormat.maxJsonBytes)),
        fullBackup,
      );
    });
  });

  group('is refused with a backup.json that has', () {
    final text = jsonOf(fullBackup);
    String twice(String field) => text.replaceFirst(field, '$field, $field');

    refuses(BackupProblem.invalidContent, {
      'no version': zipWith((json) => json.remove('schemaVersion')),
      'version 0': zipWith((json) => json['schemaVersion'] = 0),
      'a fractional version': zipWith((json) => json['schemaVersion'] = 3.5),
      'a version written as text': zipWith(
        (json) => json['schemaVersion'] = '3',
      ),
      'an earlier version': zipWith((json) => json['schemaVersion'] = 2),
      'no settings': zipWith((json) => json.remove('settings')),
      'the settings of an earlier version': zipWith(
        (json) => json['settings'] = {'highContrast': true},
      ),
      'a setting of the wrong type': zipWith(
        (json) => json['settings']['display']['highContrast'] = 'yes',
      ),
      'an unknown setting': zipWith(
        (json) => json['settings']['display']['font'] = 'large',
      ),
      'no boards': zipWith((json) => json.remove('library')),
      'boards that are null': zipWith((json) => json['library'] = null),
      'an unknown field': zipWith((json) => json['device'] = 'tablet'),
      'an unknown field on a choice': zipWith(
        (json) => json['library']['boards'][0]['choices'][0]['uses'] = 12,
      ),
      'the same choice twice': zipWith((json) {
        final choices = json['library']['boards'][0]['choices'] as List;
        choices.add(choices.first);
      }),
      'the path of a photo': zipWith(
        (json) => json['library']['boards'][0]['choices'][0]['picture'] = {
          'photo': '../../${samplePhoto.name}',
          'whole': true,
        },
      ),
      // Even printing such a value would fail.
      'lists nested thousands deep': zipWithJson(
        text.replaceFirst(
          '"shown": [',
          '"shown": [${'[' * 40000}${']' * 40000}, ',
        ),
      ),
      'a repeated field': zipWithJson(twice('"schemaVersion": 3')),
      'a repeated setting': zipWithJson(twice('"highContrast": true')),
      'a repeated field on a board': zipWithJson(twice('"name": "Test board"')),
      'a repeated field on a choice': zipWithJson(twice('"color": "teal"')),
      'a repeated field written with escapes': zipWithJson(
        text.replaceFirst(
          '"color": "teal"',
          r'"color": "red", "\u0063olor": "teal"',
        ),
      ),
    });
  });

  group('is refused when the ZIP has', () {
    final unused = ZipEntry('media/${MediaRef.of(MediaKind.photo, [9]).name}', [
      9,
    ]);
    ZipEntry photoWith({
      int flags = 0,
      int date = 0x00210000,
      List<int> extra = const [],
      int attributes = 0,
      int? crc,
      int? packedSize,
      int? size,
    }) => ZipEntry(
      photo.name,
      photo.content,
      flags: flags,
      date: date,
      extra: extra,
      attributes: attributes,
      crc: crc,
      packedSize: packedSize,
      size: size,
    );
    Uint8List zipWithPhoto(ZipEntry photo) => zip([json, recording, photo]);

    refuses(BackupProblem.invalidContent, {
      'a photo missing': zip([json, recording]),
      'a photo no choice shows': zip([json, recording, photo, unused]),
      'another photo in place of one': zip([json, recording, unused]),
      'other content under the name of a photo': zipWithPhoto(
        ZipEntry(photo.name, [9, 9, 9, 9]),
      ),
      'the same photo twice': zip([json, recording, photo, photo]),
      'two files called backup.json': zip([json, json, recording, photo]),
      'files in another order': zip([json, photo, recording]),
      'a file of another kind': zip([
        json,
        recording,
        photo,
        ZipEntry('notes.txt', utf8.encode('hello')),
      ]),
      'a folder': zip([
        json,
        ZipEntry('media/', [], attributes: 0x10),
        recording,
        photo,
      ]),
      'a link in place of a photo': zipWithPhoto(
        photoWith(attributes: 0xA1FF0000),
      ),
      'a compressed photo': zipWithPhoto(photo.compressed),
      'a compressed backup.json': zip([json.compressed, recording, photo]),
      'an encrypted photo': zipWithPhoto(photoWith(flags: 1)),
      'the size of a photo after it': zip(
        [json, recording, photo.streamed],
        directory: [json, recording, photoWith(flags: 8)],
      ),
      'the size of a compressed backup.json after it': zip(
        [json.compressed.streamed, recording, photo],
        directory: [json.compressed, recording, photo],
      ),
      'a checksum of something else': zipWithPhoto(photoWith(crc: 1)),
      'a photo larger than the file': zipWithPhoto(
        photoWith(packedSize: 0xFFFFFFFF, size: 0xFFFFFFFF),
      ),
      'a photo smaller than it is': zipWithPhoto(
        photoWith(packedSize: 3, size: 3),
      ),
      'a photo that unpacks to more than there is': zipWithPhoto(
        photoWith(size: 0x7FFFFFFF),
      ),
      'something hidden behind a photo': zipWithPhoto(
        ZipEntry(
          photo.name,
          [...photo.content, 9],
          crc: photo.crc,
          packedSize: photo.size,
          size: photo.size,
        ),
      ),
      'a date': zipWithPhoto(photoWith(date: 0x5C676A00)),
      'an extra field': zipWithPhoto(photoWith(extra: [1, 0, 1, 0, 9])),
      'a comment': zip([json, recording, photo], comment: 'hello'),
      'a directory that names another file': zip(
        [json, recording, photo],
        directory: [json, recording, unused],
      ),
    });

    test('a photo anywhere but in its place', () {
      final name = samplePhoto.name;
      for (final other in [
        name,
        '../$name',
        'media/../$name',
        'media/../media/$name',
        './media/$name',
        'media//$name',
        'media/./$name',
        '/media/$name',
        'C:/media/$name',
        'media\\$name',
        '..\\$name',
        'Media/$name',
        'media/${name.toUpperCase()}',
        'media/$name/',
        'media/$name ',
        'media/$name\x00',
        'media/${samplePhoto.digest}',
        'media/${samplePhoto.digest}.m4a',
        'media/${samplePhoto.digest}.exe',
      ]) {
        final bytes = zipWithPhoto(ZipEntry(other, photo.content));
        expect(
          () => BackupFormat.decode(bytes),
          throwsA(
            isA<BackupException>()
                .having(
                  (error) => error.problem,
                  'problem',
                  BackupProblem.invalidContent,
                )
                .having(
                  (error) => error.detail,
                  'detail',
                  '"${photo.name}" is not in its place',
                ),
          ),
          reason: other,
        );
      }
    });
  });

  group('damage is never worse than a refusal:', () {
    final small = BackupFormat.encode(smallBackup);

    test('a file cut off anywhere', () {
      for (var length = 0; length < small.length; length++) {
        expect(
          () => BackupFormat.decode(Uint8List.sublistView(small, 0, length)),
          // The first four bytes are what tells that it is a ZIP.
          throwsProblem(
            length < 4 ? BackupProblem.notBackup : BackupProblem.invalidContent,
          ),
          reason: '$length bytes',
        );
      }
    });

    test('a file with any byte changed', () {
      // Up to and including the name of its first file, it might be any ZIP.
      const nameEnd = 30 + 'backup.json'.length;
      for (final (place, bytes) in withOneByteChanged(small)) {
        expect(
          () => BackupFormat.decode(bytes),
          place < nameEnd
              ? throwsA(isA<BackupException>())
              : throwsProblem(BackupProblem.invalidContent),
          reason: 'byte $place',
        );
      }
    });

    test('an earlier file with any byte changed', () {
      // Another letter in a word is still a word, so some of these are read.
      withOneByteChanged(
        File('test/fixtures/backups/version-2.json').readAsBytesSync(),
      ).forEach((changed) => readOrRefuse(changed.$2));
    });

    // The checksums are right in these two, so that nothing but the reading of
    // settings and boards stands between the damage and the app. What is still
    // read can be exported again.
    test('a backup.json with any byte changed', () {
      for (final (_, bytes) in withOneByteChanged(
        utf8.encode(jsonOf(smallBackup)),
      )) {
        final backup = readOrRefuse(
          zip([ZipEntry('backup.json', bytes), photo]),
        );
        if (backup != null) BackupFormat.encode(backup);
      }
    });

    test('a backup.json with another kind of value anywhere', () {
      final root = jsonDecode(jsonOf(fullBackup));
      void replaceIn(dynamic parent) {
        for (final place in switch (parent) {
          Map() => parent.keys.toList(),
          List() => List.generate(parent.length, (index) => index),
          _ => const <Object>[],
        }) {
          final value = parent[place];
          for (final other in [
            null,
            true,
            -1,
            0.5,
            '',
            'x',
            <Object>[],
            <String, Object>{},
          ]) {
            parent[place] = other;
            final backup = readOrRefuse(zipWithJson(jsonEncode(root)));
            if (backup != null) BackupFormat.encode(backup);
          }
          parent[place] = value;
          replaceIn(value);
        }
      }

      replaceIn(root);
    });

    test('a file that is only noise', () {
      final random = Random(1);
      for (var i = 0; i < 2000; i++) {
        final noise = [
          for (var left = random.nextInt(200); left > 0; left--)
            random.nextInt(256),
        ];
        expect(readOrRefuse(Uint8List.fromList(noise)), isNull);
        expect(
          readOrRefuse(Uint8List.fromList([...small.take(4), ...noise])),
          isNull,
        );
      }
    });
  });
}
