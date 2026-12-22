// Trying a board out: just as the communicator has it, and without a trace.
import 'dart:async';

import 'package:carebridge/domain/board/board.dart';
import 'package:carebridge/domain/board/board_library.dart';
import 'package:carebridge/presentation/board/board_preview.dart';
import 'package:carebridge/presentation/communication_board_screen.dart';
import 'package:carebridge/presentation/widgets/caregiver_widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/board_harness.dart';
import '../../support/editor_harness.dart';
import '../../support/fake_board_library_store.dart';
import '../../support/fake_recent_choices_store.dart';
import '../../support/fake_speech_service.dart';
import '../../support/sample_boards.dart';
import '../../support/sdk_fonts.dart';
import '../../support/settings_harness.dart';

var _time = DateTime(2026);

final _inUse = boardOf(
  [
    englishChoice('food', inside: [englishChoice('rice')]),
    englishChoice('drink'),
    englishChoice('rest'),
  ],
  quickAnswers: [englishChoice('yes'), englishChoice('no')],
  options: const BoardOptions(showsRecent: true, showsClear: true),
);

final _other = boardOf([
  englishChoice('swim'),
  englishChoice('sing'),
], id: 'board-2');

Future<void> _pump(
  WidgetTester tester, {
  FakeSpeechService? speech,
  FakeRecentChoicesStore? recentStore,
  Size size = const Size(390, 844),
}) {
  _time = DateTime(2026);
  return pumpCareBridge(
    tester,
    size: size,
    speech: speech,
    recentStore: recentStore,
    boardStore: FakeBoardLibraryStore(
      BoardLibrary(boards: [_inUse, _other], activeId: _inUse.id),
    ),
    now: () => _time,
  );
}

Future<void> _open(WidgetTester tester, Widget page) async {
  unawaited(
    Navigator.of(tester.element(find.byType(CommunicationBoardScreen)))
        .push(MaterialPageRoute<void>(builder: (_) => page)),
  );
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  _time = _time.add(const Duration(seconds: 2));
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

final _close = find.byKey(const Key('preview-close'));

void main() {
  setUpAll(loadSdkFonts);

  testWidgets('everything is where the communicator has it, with the way '
      'out in place of settings', (tester) async {
    for (final size in const [
      Size(390, 844),
      Size(844, 390),
      Size(1024, 768),
    ]) {
      await _pump(tester, size: size);
      Map<String, Rect> positions() => {
        for (final id in ['food', 'drink', 'rest', 'yes', 'no'])
          id: tester.getRect(choiceFinder(id)),
        'message': tester.getRect(find.byKey(const Key('confirmation-banner'))),
        'clear': tester.getRect(find.byKey(const Key('board-clear'))),
      };
      final onBoard = positions();
      final settings = tester.getRect(find.byKey(const Key('settings-button')));
      await _open(
        tester,
        BoardPreviewScreen(app: careBridge(tester), boardId: _inUse.id),
      );
      expect(positions(), onBoard, reason: '$size');
      expect(tester.getCenter(_close), settings.center);
      expect(tester.getSize(_close).shortestSide, greaterThanOrEqualTo(56));
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('says what is chosen but remembers none of it', (tester) async {
    final speech = FakeSpeechService()..pendingSpeech = Completer();
    final recentStore = FakeRecentChoicesStore();
    await _pump(tester, speech: speech, recentStore: recentStore);
    await _open(
      tester,
      BoardPreviewScreen(app: careBridge(tester), boardId: _inUse.id),
    );
    await _tap(tester, choiceFinder('drink'));
    expect(speech.spokenPhrases, ['I want drink.']);
    expect(find.text('I want drink.'), findsOneWidget);
    await _tap(tester, _close);
    expect(speech.stopCount, 1, reason: 'nothing goes on being said');

    expect(find.byType(BoardPreviewScreen), findsNothing);
    final board = boardController(tester);
    expect(board.message, isNull);
    expect(board.sessionEvents, isEmpty);
    expect(recentStore.saved, isEmpty);
    expect(find.byKey(const Key('selected-check')), findsNothing);
  });

  testWidgets('opens from settings, and leads back there', (tester) async {
    await _pump(tester);
    await holdSettingsButton(tester);
    await tapIn(tester, settingsList, const Key('try-board'));
    expect(find.byType(BoardPreviewScreen), findsOneWidget);
    expect(boardOrder(tester), ['food', 'drink', 'rest', 'yes', 'no']);
    await _tap(tester, _close);
    expect(find.byKey(settingsList), findsOneWidget);
  });

  testWidgets('shows a board that is not in use without putting it to use', (
    tester,
  ) async {
    await _pump(tester);
    await _open(
      tester,
      BoardPreviewScreen(app: careBridge(tester), boardId: _other.id),
    );
    expect(choiceFinder('swim'), findsOneWidget);
    await _tap(tester, _close);
    expect(choiceFinder('swim'), findsNothing);
    expect(choiceFinder('food'), findsOneWidget);
  });

  testWidgets('the way back on the device leads out of a folder first', (
    tester,
  ) async {
    await _pump(tester);
    await _open(
      tester,
      BoardPreviewScreen(app: careBridge(tester), boardId: _inUse.id),
    );
    await _tap(tester, choiceFinder('food'));
    expect(choiceFinder('rice'), findsOneWidget);
    Future<void> goBack() async {
      _time = _time.add(const Duration(seconds: 2));
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
    }

    await goBack();
    expect(choiceFinder('drink'), findsOneWidget);
    expect(_close, findsOneWidget);
    await goBack();
    expect(_close, findsNothing);
  });

  testWidgets('the small picture follows the board and cannot be used by '
      'mistake', (tester) async {
    final semantics = tester.ensureSemantics();
    final speech = FakeSpeechService();
    final board = ValueNotifier(_inUse);
    addTearDown(board.dispose);
    for (final size in const [Size(390, 844), Size(844, 390)]) {
      board.value = _inUse;
      await _pump(tester, speech: speech, size: size);
      await _open(
        tester,
        ValueListenableBuilder(
          valueListenable: board,
          builder: (context, value, _) => CaregiverScaffold(
            title: 'Layout',
            children: [
              BoardPicture(app: careBridge(tester), board: value),
              TextButton(
                key: const Key('after'),
                onPressed: () {},
                child: const Text('After'),
              ),
            ],
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      final picture = find.byKey(const Key('board-picture'));
      final shape = tester.getSize(picture);
      expect(shape.aspectRatio, closeTo(size.aspectRatio, 0.01));
      expect(shape.longestSide, lessThanOrEqualTo(BoardPicture.maxExtent));
      expect(choiceFinder('food'), findsOneWidget);

      board.value = _inUse.withRemoved('food');
      await tester.pumpAndSettle();
      expect(choiceFinder('food'), findsNothing);
      expect(choiceFinder('drink'), findsOneWidget);

      await tester.tapAt(tester.getCenter(choiceFinder('drink')));
      await tester.pumpAndSettle();
      expect(speech.requests, isEmpty);
      expect(find.semantics.byLabel('drink'), findsNothing);
      expect(
        find.semantics.byLabel('How the board looks on this device'),
        findsOne,
      );
      await tester.pumpWidget(const SizedBox());
    }
    semantics.dispose();
  });
}
