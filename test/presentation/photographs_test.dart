// Photographs on the board that are missing, repaired, or very large.
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:carebridge/domain/board/board_choice.dart';
import 'package:carebridge/domain/board/board_text.dart';
import 'package:carebridge/domain/board/media_ref.dart';
import 'package:carebridge/domain/preferences/preferences.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/board_harness.dart';
import '../support/fake_board_library_store.dart';
import '../support/fake_media_store.dart';
import '../support/fake_preferences_store.dart';
import '../support/sample_boards.dart';

final _missing = find.byKey(const Key('photo-missing'), skipOffstage: false);

Future<Uint8List> _drawn(WidgetTester tester, Size size) async =>
    (await tester.runAsync(() async {
      final recorder = ui.PictureRecorder();
      Canvas(
        recorder,
      ).drawRect(Offset.zero & size, Paint()..color = const Color(0xFF80A0C0));
      final image = await recorder.endRecording().toImage(
        size.width.toInt(),
        size.height.toInt(),
      );
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      return Uint8List.sublistView(data!);
    }))!;

/// Lets photographs be read and decoded.
Future<void> _load(WidgetTester tester) async {
  for (var i = 0; i < 4; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump();
  }
}

void main() {
  late FakeMediaStore media;
  late DateTime time;

  setUp(() {
    PaintingBinding.instance.imageCache.clear();
    media = FakeMediaStore();
    time = DateTime(2026);
  });

  Future<void> pump(
    WidgetTester tester,
    List<BoardChoice> choices, {
    CardContent content = CardContent.picturesAndWords,
  }) async {
    await pumpCareBridge(
      tester,
      media: media,
      store: FakePreferencesStore(
        Preferences(display: DisplayPreferences(cardContent: content)),
      ),
      boardStore: FakeBoardLibraryStore(libraryOf(choices)),
      now: () => time,
    );
    await _load(tester);
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    time = time.add(const Duration(seconds: 2));
    await tester.tap(finder);
    await tester.pump();
    await _load(tester);
  }

  BoardChoice photographed(String label, Uint8List bytes) => englishChoice(
    label.toLowerCase(),
    label: label,
    picture: PhotoPicture(MediaRef.of(MediaKind.photo, bytes)),
  );

  testWidgets('one that is put back is shown again', (tester) async {
    final bytes = await _drawn(tester, const Size(8, 8));
    await pump(tester, [
      photographed('Mum', bytes),
      englishChoice('more', inside: [englishChoice('inside')]),
    ]);
    expect(_missing, findsOneWidget);

    await media.add(MediaKind.photo, bytes);
    await tap(tester, choiceFinder('more'));
    await tap(tester, find.byKey(const Key('board-back')));
    expect(choiceFinder('mum'), findsOneWidget);
    expect(_missing, findsNothing);
  });

  testWidgets('one that is missing gives its place to the words when cards '
      'show pictures alone', (tester) async {
    final kept = await _drawn(tester, const Size(8, 8));
    await media.add(MediaKind.photo, kept);
    await pump(tester, [
      photographed('Mum', await _drawn(tester, const Size(9, 9))),
      photographed('Dad', kept),
    ], content: CardContent.pictures);
    expect(find.text('Mum'), findsOneWidget);
    expect(find.text('Dad'), findsNothing);
  });

  testWidgets('one from a backup made elsewhere takes no more memory than '
      'those the app keeps', (tester) async {
    const longest = BoardLimits.maxPhotoSide;
    for (final (original, shown) in [
      (const Size(2000, 1000), const Size(768, 384)),
      (const Size(500, 2000), const Size(192, 768)),
      (const Size(40, 20), const Size(40, 20)),
    ]) {
      expect(shown.longestSide, lessThanOrEqualTo(longest));
      final bytes = await _drawn(tester, original);
      await media.add(MediaKind.photo, bytes);
      await pump(tester, [photographed('Mum', bytes)]);
      final image = tester.widget<RawImage>(find.byType(RawImage)).image!;
      expect(Size(image.width.toDouble(), image.height.toDouble()), shown);
      await tester.pumpWidget(const SizedBox());
    }
  });
}
