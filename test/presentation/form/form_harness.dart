import 'dart:async';
import 'dart:math' as math;

import 'package:carebridge/domain/board/board.dart';
import 'package:carebridge/domain/board/board_choice.dart';
import 'package:carebridge/domain/board/board_language.dart';
import 'package:carebridge/domain/board/board_library.dart';
import 'package:carebridge/domain/vocabulary/ready_made_boards.dart';
import 'package:carebridge/presentation/caregiver_route.dart';
import 'package:carebridge/presentation/choices/choice_form_screen.dart';
import 'package:carebridge/presentation/communication_board_screen.dart';
import 'package:carebridge/presentation/widgets/caregiver_widgets.dart';
import 'package:carebridge/presentation/widgets/communication_choice_card.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/board_harness.dart';
import '../../support/editor_harness.dart';
import '../../support/fake_board_library_store.dart';
import '../../support/fake_media_store.dart';
import '../../support/fake_photo_source.dart';
import '../../support/fake_preferences_store.dart';
import '../../support/fake_speech_service.dart';
import '../../support/fake_voice_recorder.dart';
import '../../support/sample_boards.dart';

/// Shows and says both languages, Vietnamese first.
const bothLanguages = BoardLanguages(
  shown: [BoardLanguage.vietnamese, BoardLanguage.english],
  spoken: [BoardLanguage.vietnamese],
);

/// The original choices on a board in both languages.
BoardLibrary bilingualLibrary() {
  final library = ReadyMadeBoards.originalLibrary();
  return library.withBoard(library.active.withLanguages(bothLanguages));
}

/// A device made of fakes with CareBridge on it. What it keeps is still
/// there when CareBridge is started again.
class FormDevice {
  FormDevice([BoardLibrary? library]) : boards = FakeBoardLibraryStore(library);
  final FakeBoardLibraryStore boards;
  final media = FakeMediaStore();
  final preferences = FakePreferencesStore();
  final speech = FakeSpeechService();
  final recorder = FakeVoiceRecorder();
  final photos = FakePhotoSource(samplePhotoBytes);
  bool hasMicrophone = true;
  bool hasPhotos = true;

  BoardChoice saved(String id) => boards.saved!.active.byId(id)!;

  Future<void> start(
    WidgetTester tester, {
    Size size = const Size(390, 844),
    double textScale = 1,
    bool systemHighContrast = false,
    bool disableAnimations = false,
  }) async {
    // A press that would miss is a mistake in the test or in the page.
    WidgetController.hitTestWarningShouldBeFatal = true;
    addTearDown(() => WidgetController.hitTestWarningShouldBeFatal = false);
    await tester.pumpWidget(const SizedBox());
    await pumpCareBridge(
      tester,
      size: size,
      textScale: textScale,
      systemHighContrast: systemHighContrast,
      disableAnimations: disableAnimations,
      speech: speech,
      boardStore: boards,
      media: media,
      store: preferences,
      recorder: hasMicrophone ? recorder : null,
      photos: hasPhotos ? photos : null,
    );
  }
}

/// Opens the form over the board: to change the choice called [editing], or
/// to add one to [place].
Future<void> openForm(
  WidgetTester tester, {
  String? editing,
  BoardPlace place = BoardPlace.home,
}) async {
  final app = careBridge(tester);
  final board = app.library.active;
  final context = tester.element(find.byType(CommunicationBoardScreen));
  unawaited(
    Navigator.of(context).push(
      caregiverRoute<void>(
        context,
        (_) => ChoiceFormScreen(
          app: app,
          boardId: board.id,
          place: place,
          editing: editing == null ? null : board.byId(editing),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// How far the form is scrolled.
ScrollPosition pagePosition(WidgetTester tester) => tester
    .state<ScrollableState>(inList(formList, find.byType(Scrollable)).first)
    .position;

/// Scrolls the form, however long it is, until [finder] is in the middle.
Future<void> show(WidgetTester tester, Finder finder) async {
  final page = pagePosition(tester);
  if (finder.evaluate().isEmpty) page.jumpTo(0);
  await tester.pump();
  while (finder.evaluate().isEmpty && page.pixels < page.maxScrollExtent) {
    page.jumpTo(math.min(page.pixels + 400, page.maxScrollExtent));
    await tester.pump();
  }
  await Scrollable.ensureVisible(tester.element(finder), alignment: 0.5);
  await tester.pumpAndSettle();
}

Future<void> press(WidgetTester tester, String key) async {
  await show(tester, find.byKey(Key(key)));
  await tester.tap(find.byKey(Key(key)));
  await tester.pumpAndSettle();
}

/// Presses an answer in the question that is open.
Future<void> answer(WidgetTester tester, String key) async {
  await tester.ensureVisible(find.byKey(Key(key)));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(Key(key)));
  await tester.pumpAndSettle();
}

Future<void> type(WidgetTester tester, String key, String text) async {
  await show(tester, find.byKey(Key(key)));
  await tester.enterText(find.byKey(Key(key)), text);
  await tester.pumpAndSettle();
}

/// Types the words of one language. Every language but English has its code
/// at the end of its keys.
Future<void> typeWords(
  WidgetTester tester, {
  String label = 'Swim',
  String phrase = 'I want to swim.',
  String language = '',
}) async {
  await type(tester, 'choice-label-field$language', label);
  await type(tester, 'choice-phrase-field$language', phrase);
}

/// Leaves the time a finger needs to find a button that has just changed.
Future<void> wait(WidgetTester tester, [int seconds = 1]) async {
  for (var second = 0; second < seconds; second++) {
    await tester.pump(const Duration(seconds: 1));
  }
}

/// Records the phrase of one language from start to end.
Future<void> record(WidgetTester tester, {String language = ''}) async {
  await press(tester, 'recording-button$language');
  await wait(tester);
  await press(tester, 'recording-button$language');
  await wait(tester);
}

void hideApp(WidgetTester tester) {
  const [
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
  ].forEach(tester.binding.handleAppLifecycleStateChanged);
}

void showApp(WidgetTester tester) {
  const [
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ].forEach(tester.binding.handleAppLifecycleStateChanged);
}

bool isFormOpen() => find.byType(ChoiceFormScreen).evaluate().isNotEmpty;

/// What the bottom of the page says about the latest thing done, or null.
CaregiverStatus? status(WidgetTester tester) {
  for (final name in ['choice-form-status', 'choice-save-error']) {
    final finder = find.byKey(Key(name));
    if (finder.evaluate().isNotEmpty) {
      return tester.widget<CaregiverStatus>(finder);
    }
  }
  return null;
}

/// The picture on the card at the top of the form, or null while none is
/// picked.
Future<ChoicePicture?> previewedPicture(WidgetTester tester) async {
  final preview = find.byKey(const Key('choice-form-preview'));
  await show(tester, preview);
  final card = find.descendant(
    of: preview,
    matching: find.byType(CommunicationChoiceCard),
  );
  return card.evaluate().isEmpty
      ? null
      : tester.widget<CommunicationChoiceCard>(card).choice.picture;
}

/// The words on a button of the form.
String buttonText(WidgetTester tester, String key) => tester
    .widget<Text>(
      find.descendant(of: find.byKey(Key(key)), matching: find.byType(Text)),
    )
    .data!;

bool isEnabled(WidgetTester tester, String key) => tester
    .widget<ButtonStyleButton>(
      find.descendant(
        of: find.byKey(Key(key)),
        matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
      ),
    )
    .enabled;

/// Every text in sight inside [finder], in order.
List<String> textsIn(WidgetTester tester, Finder finder) => [
  for (final text in tester.widgetList<Text>(
    find.descendant(of: finder, matching: find.byType(Text)),
  ))
    text.data ?? text.textSpan!.toPlainText(),
];

/// What is said about the recording in one language.
List<String> recordingTexts(WidgetTester tester, {String language = ''}) =>
    textsIn(tester, find.byKey(Key('recording-stage$language')));
