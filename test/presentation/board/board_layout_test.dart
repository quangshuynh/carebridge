// The fullest boards a caregiver can make, on every size of device: nothing
// overlaps, every choice can be reached and touched, and words stay whole.
import 'package:carebridge/domain/board/board.dart';
import 'package:carebridge/domain/board/board_choice.dart';
import 'package:carebridge/domain/board/board_language.dart';
import 'package:carebridge/domain/board/board_library.dart';
import 'package:carebridge/domain/board/vietnamese_self.dart';
import 'package:carebridge/domain/preferences/preferences.dart';
import 'package:carebridge/domain/vocabulary/ready_made_boards.dart';
import 'package:carebridge/presentation/board/board_plan.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/board_harness.dart';
import '../../support/fake_board_library_store.dart';
import '../../support/fake_preferences_store.dart';
import '../../support/sample_boards.dart';
import '../../support/sdk_fonts.dart';

const _phone = FakeViewPadding(top: 47, bottom: 34);
const _phoneLandscape = FakeViewPadding(left: 47, right: 47, bottom: 21);
const _tablet = FakeViewPadding(top: 24, bottom: 20);

const _viewports = [
  (name: 'a narrow phone', size: Size(320, 568), padding: _phone),
  (name: 'a phone', size: Size(390, 844), padding: _phone),
  (name: 'a large phone', size: Size(430, 932), padding: _phone),
  (
    name: 'a narrow phone held sideways',
    size: Size(568, 320),
    padding: FakeViewPadding.zero,
  ),
  (
    name: 'a phone held sideways',
    size: Size(844, 390),
    padding: _phoneLandscape,
  ),
  (name: 'a tablet', size: Size(768, 1024), padding: _tablet),
  (name: 'a tablet held sideways', size: Size(1024, 768), padding: _tablet),
  (
    name: 'a large tablet held sideways',
    size: Size(1366, 1024),
    padding: _tablet,
  ),
  (name: 'half a tablet', size: Size(507, 1024), padding: _tablet),
  // Tablets show apps in windows like these on a large screen.
  (
    name: 'a desktop window',
    size: Size(1440, 900),
    padding: FakeViewPadding.zero,
  ),
  (
    name: 'a full desktop screen',
    size: Size(1920, 1080),
    padding: FakeViewPadding.zero,
  ),
  (
    name: 'a low, wide desktop window',
    size: Size(1280, 480),
    padding: FakeViewPadding.zero,
  ),
];

const _bothLanguages = BoardLanguages(
  shown: [BoardLanguage.vietnamese, BoardLanguage.english],
  spoken: [BoardLanguage.vietnamese],
);

/// As long as labels may be, with phrases to match.
BoardChoice _wordy(String id, {List<BoardChoice>? inside}) => BoardChoice(
  id: id,
  words: const {
    BoardLanguage.english: ChoiceWords(
      label: 'Headphones with my music',
      phrase: 'Can you help me find my headphones, please?',
    ),
    BoardLanguage.vietnamese: ChoiceWords(
      label: 'Nghe nhạc bằng tai nghe',
      phrase: 'Tìm giùm con cái tai nghe để con nghe nhạc nha.',
    ),
  },
  picture: const IconPicture('headphones'),
  colorId: 'yellow',
  folder: inside == null ? null : ChoiceFolder(choices: inside),
);

Board _everyday(BoardLanguages languages, {BoardOptions? options}) {
  final board = ReadyMadeBoards.build(
    ReadyMadeBoard.everyday,
    name: 'Home',
    languages: languages,
    self: VietnameseSelf.con,
  );
  return options == null ? board : board.withOptions(options);
}

final _boards = {
  'the everyday board': _everyday(BoardLanguages.english),
  'the everyday board in two languages': _everyday(_bothLanguages),
  'the everyday board with all buttons, six at a time': _everyday(
    _bothLanguages,
    options: const BoardOptions(
      choicesPerPage: 6,
      showsFavorites: true,
      showsRecent: true,
      showsClear: true,
    ),
  ),
  for (final (name, choicesPerPage) in const [
    ('as many long choices as a page may have', 24),
    ('as many long choices as a page may have, all at once', null),
  ])
    name: boardOf(
      [
        _wordy('folder', inside: [_wordy('inside')]),
        for (var i = 2; i <= 24; i++) _wordy('c$i'),
      ],
      quickAnswers: _everyday(_bothLanguages).quickAnswers,
      languages: _bothLanguages,
      options: BoardOptions(
        choicesPerPage: choicesPerPage,
        showsFavorites: true,
        showsRecent: true,
        showsClear: true,
      ),
    ),
  // The most that the narrowest phone shows on one page.
  'twelve long choices, all at once': boardOf([
    for (var i = 1; i <= 12; i++) _wordy('n$i'),
  ], languages: _bothLanguages),
};

Finder _part(String key) => find.byKey(Key(key));

/// What has a key below [top]. These pages are full, and a finder walks all of
/// one for each question; this walks it once.
Map<String, Element> _keyed(Element top) {
  final found = <String, Element>{};
  void visit(Element element) {
    if (element.widget.key case ValueKey<String>(:final value)) {
      found.putIfAbsent(value, () => element);
    }
    element.debugVisitOnstageChildren(visit);
  }

  visit(top);
  return found;
}

List<RenderParagraph> _paragraphsIn(Element top) {
  final found = <RenderParagraph>[];
  void visit(Element element) {
    if (element.renderObject case final RenderParagraph paragraph
        when element is RenderObjectElement) {
      found.add(paragraph);
    }
    element.debugVisitOnstageChildren(visit);
  }

  visit(top);
  return found;
}

Rect _rectOf(RenderObject? object) {
  final box = object! as RenderBox;
  return MatrixUtils.transformRect(
    box.getTransformTo(null),
    Offset.zero & box.size,
  );
}

/// Checks one page as it is shown and returns the choices on it.
Set<String> _checkPage(
  WidgetTester tester,
  Board board,
  Size size,
  String where, {
  required bool showsMessage,
}) {
  expect(tester.takeException(), isNull, reason: where);
  final screen = Offset.zero & size;
  final keyed = _keyed(tester.binding.rootElement!);
  final shown = {
    for (final choice in board.everyChoice)
      choice: ?keyed['choice-${choice.id}'],
  };
  expect(keyed, contains('settings-button'), reason: where);
  if (showsMessage) {
    expect(keyed, contains('confirmation-banner'), reason: where);
  }
  final parts = <String, Rect>{
    for (final key in const [
      'confirmation-banner',
      'settings-button',
      'board-back',
      'board-place',
      'board-favorites',
      'board-recent',
      'board-clear',
      'board-previous',
      'board-next',
    ])
      if (keyed[key] case final part?) key: _rectOf(part.renderObject),
    for (final MapEntry(key: choice, value: card) in shown.entries)
      choice.id: _rectOf(card.renderObject),
  };
  for (final MapEntry(key: name, value: rect) in parts.entries) {
    expect(
      screen.inflate(0.01).intersect(rect),
      rect,
      reason: '$where: $name is on screen',
    );
    for (final MapEntry(key: other, value: otherRect) in parts.entries) {
      if (name == other) continue;
      expect(
        rect.deflate(0.01).overlaps(otherRect),
        isFalse,
        reason: '$where: $name and $other',
      );
    }
  }
  for (final MapEntry(key: choice, value: card) in shown.entries) {
    final rect = parts[choice.id]!;
    expect(
      tester
          .hitTestOnBinding(rect.center)
          .path
          .any((entry) => entry.target == card.renderObject),
      isTrue,
      reason: '$where: ${choice.id} can be touched',
    );
    final isQuick = board.placeOf(choice.id) == BoardPlace.quickAnswers;
    expect(
      rect.shortestSide,
      greaterThanOrEqualTo(isQuick ? 56 : BoardPlan.minCellExtent),
      reason: '$where: ${choice.id}',
    );
    final label = choice.labelIn(board.languages.shown);
    final words = _paragraphsIn(card)
        .where((paragraph) => paragraph.text.toPlainText() == label)
        .toList();
    expect(words, hasLength(1), reason: '$where: $label');
    final paragraph = words.single;
    expect(
      paragraph.didExceedMaxLines,
      isFalse,
      reason: '$where: "$label" is whole',
    );
    expect(
      paragraph.getMaxIntrinsicHeight(paragraph.size.width),
      lessThanOrEqualTo(paragraph.size.height + 0.01),
      reason: '$where: "$label" has the height it needs',
    );
    final wordsRect = _rectOf(paragraph);
    expect(
      rect.deflate(6).inflate(0.01).intersect(wordsRect),
      wordsRect,
      reason: '$where: "$label" is clear of the border of its card',
    );
    final marks = _keyed(card);
    for (final mark in ['selected-check', 'folder-mark']) {
      if (marks[mark] case final found?) {
        expect(
          _rectOf(found.renderObject).overlaps(wordsRect),
          isFalse,
          reason: '$where: $mark covers "$label"',
        );
      }
    }
  }
  return {for (final choice in shown.keys) choice.id};
}

void main() {
  setUpAll(loadSdkFonts);

  for (final (:name, :size, :padding) in _viewports) {
    testWidgets('on $name', (tester) async {
      var time = DateTime(2026);
      Future<void> tap(Finder finder) async {
        await tester.tap(finder);
        await tester.pump();
        // Until what is on the page can be chosen.
        time = time.add(const Duration(seconds: 2));
      }

      for (final MapEntry(key: boardName, value: board) in _boards.entries) {
        for (final textScale in [1.0, 2.0]) {
          for (final display in const [
            DisplayPreferences(),
            DisplayPreferences(
              highContrast: true,
              darkBackground: true,
              showsMessage: false,
            ),
          ]) {
            await pumpCareBridge(
              tester,
              size: size,
              padding: padding,
              textScale: textScale,
              now: () => time,
              boardStore: FakeBoardLibraryStore(
                BoardLibrary(boards: [board], activeId: board.id),
              ),
              store: FakePreferencesStore(Preferences(display: display)),
            );
            final where =
                '$boardName on $name at ${textScale}x, message '
                '${display.showsMessage}';
            Set<String> check() => _checkPage(
              tester,
              board,
              size,
              where,
              showsMessage: display.showsMessage,
            );

            final home = {
              ...check(),
              for (final choice in board.quickAnswers) choice.id,
            };
            final hasMorePages = _part('board-next').evaluate().isNotEmpty;
            for (var i = 0; hasMorePages && i < 24; i++) {
              final before = home.length;
              await tap(_part('board-next'));
              home.addAll(check());
              if (home.length == before) break;
            }
            expect(home, {
              for (final choice in board.quickAnswers) choice.id,
              for (final choice in board.choices) choice.id,
            }, reason: '$where: every choice can be reached');

            final last = board.choices.last;
            await tap(choiceFinder(last.id));
            check();
            if (board.quickAnswers.lastOrNull case final answer?) {
              await tap(choiceFinder(answer.id));
              check();
            }
            await tester.pumpWidget(const SizedBox());
          }
        }
      }
    });
  }

  testWidgets('a page is never down to a few choices on a small phone', (
    tester,
  ) async {
    for (final (size, padding, count) in const [
      (Size(320, 568), FakeViewPadding(top: 20), 6),
      (Size(360, 640), FakeViewPadding(top: 24, bottom: 48), 6),
      (Size(568, 320), FakeViewPadding.zero, 6),
      (Size(640, 360), FakeViewPadding(top: 24), 9),
      (Size(844, 390), _phoneLandscape, 12),
      (Size(390, 844), _phone, 12),
    ]) {
      for (final languages in const [BoardLanguages.english, _bothLanguages]) {
        final board = _everyday(languages);
        await pumpCareBridge(
          tester,
          size: size,
          padding: padding,
          boardStore: FakeBoardLibraryStore(
            BoardLibrary(boards: [board], activeId: board.id),
          ),
        );
        final shown = [
          for (final choice in board.choices)
            if (choiceFinder(choice.id).evaluate().isNotEmpty) choice.id,
        ];
        expect(shown, hasLength(count), reason: '$size, ${languages.shown}');
        await tester.pumpWidget(const SizedBox());
      }
    }
  });

  testWidgets('a very small window scrolls as a whole rather than shrink '
      'what must be touched', (tester) async {
    await pumpCareBridge(
      tester,
      size: const Size(320, 330),
      boardStore: FakeBoardLibraryStore(
        BoardLibrary(
          boards: [_everyday(BoardLanguages.english)],
          activeId: 'board-1',
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(tester.getSize(choiceFinder('yes')).shortestSide, greaterThan(56));
    await tester.ensureVisible(choiceFinder('yes'));
    await tester.pump();
    expect(choiceFinder('yes').hitTestable(), findsOneWidget);
  });
}
