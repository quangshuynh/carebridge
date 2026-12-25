// Trying the touch settings out: what counts, without saying or keeping it.
import 'dart:async';

import 'package:carebridge/domain/board/board_library.dart';
import 'package:carebridge/domain/preferences/preferences.dart';
import 'package:carebridge/presentation/communication_board_screen.dart';
import 'package:carebridge/presentation/settings/touch_practice.dart';
import 'package:carebridge/presentation/widgets/caregiver_widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/board_harness.dart';
import '../../support/fake_board_library_store.dart';
import '../../support/fake_speech_service.dart';
import '../../support/sample_boards.dart';

var _time = DateTime(2026);

final _board = boardOf([
  englishChoice('food', inside: [englishChoice('rice', isVisible: false)]),
  englishChoice('swim', isVisible: false),
  englishChoice('sing'),
]);

Future<void> _open(WidgetTester tester, {FakeSpeechService? speech}) async {
  _time = DateTime(2026);
  await pumpCareBridge(
    tester,
    speech: speech,
    boardStore: FakeBoardLibraryStore(
      BoardLibrary(boards: [_board], activeId: _board.id),
    ),
    now: () => _time,
  );
  final app = careBridge(tester);
  unawaited(
    Navigator.of(tester.element(find.byType(CommunicationBoardScreen))).push(
      MaterialPageRoute<void>(
        builder: (_) => CaregiverScaffold(
          title: 'Touch',
          children: [TouchPractice(app: app)],
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Finder get _card => choiceFinder('sing');
String _count(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(const Key('touch-tried'))).data!;

Future<void> _tapAfter(WidgetTester tester, Duration wait) async {
  _time = _time.add(wait);
  await tester.tap(_card);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('counts what would count on the board and says none of it', (
    tester,
  ) async {
    final speech = FakeSpeechService();
    await _open(tester, speech: speech);
    expect(_card, findsOneWidget, reason: 'the first choice that is spoken');
    expect(_count(tester), 'Not chosen yet');

    await _tapAfter(tester, Duration.zero);
    expect(_count(tester), 'Chosen once');
    await _tapAfter(tester, const Duration(milliseconds: 300));
    expect(_count(tester), 'Chosen once');
    await _tapAfter(tester, const Duration(milliseconds: 700));
    expect(_count(tester), 'Chosen 2 times');

    expect(speech.requests, isEmpty);
    expect(boardController(tester).sessionEvents, isEmpty);
    expect(boardController(tester).message, isNull);
  });

  testWidgets('follows the touch settings as they change', (tester) async {
    await _open(tester);
    final preferences = careBridge(tester).preferences;
    await preferences.updateTouch(
      (touch) => touch.copyWith(repeatPause: RepeatPause.two),
    );
    await _tapAfter(tester, Duration.zero);
    await _tapAfter(tester, const Duration(seconds: 1));
    expect(_count(tester), 'Chosen once');
    await _tapAfter(tester, const Duration(seconds: 2));
    expect(_count(tester), 'Chosen 2 times');

    await preferences.updateTouch(
      (touch) => touch.copyWith(hold: HoldTime.long),
    );
    await tester.pumpAndSettle();
    await _tapAfter(tester, const Duration(seconds: 5));
    expect(_count(tester), 'Chosen 2 times', reason: 'a tap is too short');
    final finger = await tester.startGesture(tester.getCenter(_card));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump(const Duration(seconds: 1));
    await finger.up();
    await tester.pumpAndSettle();
    expect(_count(tester), 'Chosen 3 times');
  });

  testWidgets('reads out how often it was chosen', (tester) async {
    final semantics = tester.ensureSemantics();
    await _open(tester);
    await _tapAfter(tester, Duration.zero);
    expect(
      tester.getSemantics(find.byKey(const Key('touch-tried'))),
      isSemantics(label: 'Chosen once', isLiveRegion: true),
    );
    semantics.dispose();
  });
}
