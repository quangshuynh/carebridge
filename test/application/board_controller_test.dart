// What choosing something does: shown first, said in the board's languages,
// never undone by a failing voice, and always possible to stop, take back,
// or change.
import 'dart:async';

import 'package:carebridge/application/board_controller.dart';
import 'package:carebridge/domain/board/board.dart';
import 'package:carebridge/domain/board/board_choice.dart';
import 'package:carebridge/domain/board/board_language.dart';
import 'package:carebridge/domain/board/board_page.dart';
import 'package:carebridge/domain/preferences/preferences.dart';
import 'package:carebridge/domain/vocabulary/ready_made_boards.dart';
import 'package:carebridge/services/speech_service.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_recent_choices_store.dart';
import '../support/fake_speech_service.dart';
import '../support/fake_tactile_feedback.dart';
import '../support/sample_boards.dart';

void main() {
  late FakeSpeechService speech;
  late FakeTactileFeedback haptics;
  late FakeRecentChoicesStore recent;
  late BoardController controller;
  late DateTime time;
  late Preferences preferences;
  late int notifications;

  void start([Board? board]) {
    speech = FakeSpeechService();
    haptics = FakeTactileFeedback();
    recent = FakeRecentChoicesStore();
    preferences = Preferences.standard;
    time = DateTime.utc(2026, 9, 20);
    controller = BoardController(
      speechService: speech,
      tactileFeedback: haptics,
      recentStore: recent,
      board: board ?? ReadyMadeBoards.originalLibrary().active,
      preferences: () => preferences,
      now: () => time,
    );
    notifications = 0;
    controller.addListener(() => notifications++);
  }

  void wait(int milliseconds) =>
      time = time.add(Duration(milliseconds: milliseconds));

  Future<bool> choose(String id) =>
      controller.activate(controller.board.byId(id)!);

  String? chosen() => controller.message?.choice.id;

  List<String?> onPage() => [for (final choice in controller.slots) choice?.id];

  setUp(start);

  group('choosing', () {
    test('shows, says, and records the configured phrase', () async {
      expect(await choose('drive'), isTrue);
      expect(controller.message!.choice, controller.board.byId('drive'));
      expect(speech.requests.single, [
        const SpokenPhrase('I want to go for a drive.', BoardLanguage.english),
      ]);
      final event = controller.sessionEvents.single;
      expect(event.choiceId, 'drive');
      expect(event.phrase, 'I want to go for a drive.');
      expect(event.occurredAt, time);
      expect(haptics.acknowledgements, 1);
    });

    test('a hidden choice does nothing', () async {
      final hidden = controller.board.byId('drive')!.copyWith(isVisible: false);
      expect(await controller.activate(hidden), isFalse);
      expect(controller.message, isNull);
      expect(speech.requests, isEmpty);
      expect(haptics.acknowledgements, 0);
    });

    test('something else is possible while the first is still said', () async {
      speech.pendingSpeech = Completer();
      final first = choose('drive');
      final second = choose('help');
      expect(chosen(), 'help');
      expect(controller.sessionEvents.map((event) => event.choiceId), [
        'drive',
        'help',
      ]);
      expect(speech.spokenPhrases, [
        'I want to go for a drive.',
        'I need help.',
      ]);
      speech.pendingSpeech!.complete();
      expect(await first, isTrue);
      expect(await second, isTrue);
    });

    test('is never undone by a voice that fails', () async {
      speech.error = StateError('voice unavailable');
      expect(await choose('help'), isTrue);
      expect(chosen(), 'help');
      expect(controller.sessionEvents, hasLength(1));
      expect(controller.isSpeaking, isFalse);
    });

    for (final synchronous in [true, false]) {
      test('is never affected by a vibration that fails '
          '(${synchronous ? 'sync' : 'async'})', () async {
        haptics
          ..error = StateError('no vibrator')
          ..throwSynchronously = synchronous;
        expect(await choose('help'), isTrue);
        expect(chosen(), 'help');
        expect(speech.spokenPhrases, ['I need help.']);
      });
    }

    test('does nothing after disposal', () async {
      final help = controller.board.byId('help')!;
      controller.dispose();
      expect(await controller.activate(help), isFalse);
      expect(speech.requests, isEmpty);
    });

    test('speech finishing after disposal is harmless', () async {
      speech.pendingSpeech = Completer();
      final activation = choose('rest');
      controller.dispose();
      speech.pendingSpeech!.complete();
      expect(await activation, isTrue);
    });
  });

  group('the preferences', () {
    test('can turn speech and vibration off, one without the other', () async {
      preferences = const Preferences(sound: SoundPreferences(speaks: false));
      await choose('help');
      expect(speech.requests, isEmpty);
      expect(controller.isSpeaking, isFalse);
      expect(chosen(), 'help');
      expect(haptics.acknowledgements, 1);

      preferences = const Preferences(sound: SoundPreferences(vibrates: false));
      await choose('food');
      expect(speech.spokenPhrases, ['I would like something to eat.']);
      expect(haptics.acknowledgements, 1);
    });

    test('reach the voice as they are when something is chosen', () async {
      const slow = SoundPreferences(
        pace: SpeechPace.slower,
        volume: SpeechVolume.quiet,
      );
      preferences = const Preferences(sound: slow);
      await choose('help');
      expect(speech.sounds, [slow]);
    });
  });

  group('the same choice again', () {
    test('counts as an accident only for a short time', () async {
      expect(await choose('drive'), isTrue);
      wait(599);
      expect(await choose('drive'), isFalse);
      expect(speech.requests, hasLength(1));
      expect(haptics.acknowledgements, 1, reason: 'no feedback either');
      wait(1);
      expect(await choose('drive'), isTrue);
      expect(controller.sessionEvents, hasLength(2));
    });

    test('never waits for speech that does not end', () async {
      speech.pendingSpeech = Completer();
      unawaited(choose('drink'));
      expect(await choose('drink'), isFalse, reason: 'answers at once');
      wait(600);
      unawaited(choose('drink'));
      await pumpEventQueue();
      expect(speech.requests, hasLength(2));
    });

    test('is not blocked by a clock moved backwards', () async {
      await choose('help');
      wait(-3600000);
      expect(await choose('help'), isTrue);
    });

    test('is deliberate after another choice', () async {
      for (final id in ['food', 'drink', 'food']) {
        expect(await choose(id), isTrue, reason: id);
      }
    });

    test('is deliberate after leaving the board', () async {
      await choose('help');
      await controller.stopSpeech();
      expect(await choose('help'), isTrue);
    });

    for (final (pause, blockedAt, freeAt) in [
      (RepeatPause.none, null, 0),
      (RepeatPause.two, 1999, 2000),
      (RepeatPause.five, 4999, 5000),
    ]) {
      test('follows the chosen pause: ${pause.id}', () async {
        preferences = Preferences(touch: TouchPreferences(repeatPause: pause));
        await choose('help');
        expect(await choose('food'), isTrue, reason: 'another is never held');
        await choose('help');
        if (blockedAt != null) {
          wait(blockedAt);
          expect(await choose('help'), isFalse);
          wait(-blockedAt);
        }
        wait(freeAt);
        expect(await choose('help'), isTrue);
      });
    }
  });

  group('speaking', () {
    test('lasts until the voice is done', () async {
      speech.pendingSpeech = Completer();
      final activation = choose('help');
      expect(controller.isSpeaking, isTrue);
      expect(notifications, 1, reason: 'chosen and speaking are one change');
      speech.pendingSpeech!.complete();
      await activation;
      expect(controller.isSpeaking, isFalse);
      expect(notifications, 2);
    });

    test('goes on for a newer choice when an earlier one ends late', () async {
      final first = speech.pendingSpeech = Completer();
      final drive = choose('drive');
      final second = speech.pendingSpeech = Completer();
      final help = choose('help');
      notifications = 0;
      first.complete();
      await drive;
      expect(controller.isSpeaking, isTrue);
      expect(notifications, 0);
      expect(chosen(), 'help');
      second.complete();
      await help;
      expect(controller.isSpeaking, isFalse);
    });

    test('can be stopped, which keeps what was communicated', () async {
      speech.pendingSpeech = Completer();
      unawaited(choose('rest'));
      await controller.stopSpeech();
      expect(speech.stopCount, 1);
      expect(controller.isSpeaking, isFalse);
      expect(chosen(), 'rest');
      expect(controller.sessionEvents, hasLength(1));
    });

    test('an engine that fails to stop changes nothing', () async {
      await choose('rest');
      speech.error = StateError('engine gone');
      await controller.stopSpeech();
      expect(chosen(), 'rest');
    });

    test('ends when the message is taken back', () async {
      speech.pendingSpeech = Completer();
      unawaited(choose('rest'));
      await controller.clearMessage();
      expect(controller.message, isNull);
      expect(controller.isSpeaking, isFalse);
      expect(speech.stopCount, 1);
      speech.pendingSpeech = null;
      expect(await choose('rest'), isTrue, reason: 'chosen again at once');
    });
  });

  group('two languages', () {
    setUp(() {
      start(
        fullLibrary().active.copyWith(
          languages: const BoardLanguages(
            shown: [BoardLanguage.english],
            spoken: [BoardLanguage.vietnamese, BoardLanguage.english],
          ),
        ),
      );
    });

    test('are said in order, with a recording where there is one', () async {
      await choose('custom-1');
      expect(speech.requests.single, [
        SpokenPhrase(
          'Con muốn đi bơi.',
          BoardLanguage.vietnamese,
          recording: sampleRecording,
        ),
        const SpokenPhrase('I want to go swimming.', BoardLanguage.english),
      ]);
      expect(controller.message!.shownIn, [BoardLanguage.english]);
    });

    test('a choice without a translation is still said', () async {
      controller.showBoard(
        controller.board.withLanguages(
          const BoardLanguages(
            shown: [BoardLanguage.vietnamese],
            spoken: [BoardLanguage.vietnamese],
          ),
        ),
      );
      await choose('drink');
      expect(speech.spokenPhrases, ['I want drink.']);
      expect(controller.message!.shownIn, [BoardLanguage.english]);
    });
  });

  group('pages', () {
    final board = boardOf(
      [
        englishChoice(
          'drinks',
          inside: [
            englishChoice('water'),
            englishChoice('hot', inside: [englishChoice('tea')]),
            englishChoice('juice', isVisible: false),
          ],
        ),
        englishChoice('drive'),
      ],
      quickAnswers: [englishChoice('stop')],
      favoriteIds: ['tea', 'drive'],
      options: const BoardOptions(showsFavorites: true, showsRecent: true),
    );

    setUp(() => start(board));

    test('open from a folder and lead back', () async {
      expect(controller.canGoBack, isFalse);
      expect(onPage(), ['drinks', 'drive']);
      await choose('drinks');
      expect(controller.page, const BoardPage.folder('drinks'));
      expect(onPage(), ['water', 'hot']);
      expect(chosen(), 'drinks', reason: 'the folder says its phrase too');
      wait(400);
      await choose('hot');
      expect(onPage(), ['tea']);
      wait(400);
      controller.goBack();
      expect(onPage(), ['water', 'hot']);
      wait(400);
      controller.goBack();
      expect(controller.page, BoardPage.home);
      expect(chosen(), 'hot', reason: 'going back takes nothing back');
    });

    test('a folder can open without saying anything', () async {
      controller.showBoard(
        controller.board.withFolderSpeech('drinks', saysPhrase: false),
      );
      await choose('drinks');
      expect(controller.page, const BoardPage.folder('drinks'));
      expect(speech.requests, isEmpty);
      expect(controller.message, isNull);
      expect(controller.sessionEvents, isEmpty);
      expect(haptics.acknowledgements, 1);
    });

    test(
      'the second tap of a double tap never chooses what appeared',
      () async {
        await choose('drinks');
        wait(150);
        expect(await choose('water'), isFalse);
        controller
          ..goBack()
          ..openPage(BoardPage.favorites)
          ..turnTo(1);
        expect(controller.page, const BoardPage.folder('drinks'));
        expect(controller.turnedTo, 0);
        expect(chosen(), 'drinks');
        // The quick answers did not move, so they always answer.
        expect(await choose('stop'), isTrue);
        wait(250);
        expect(await choose('water'), isTrue);
      },
    );

    test('favorites open from anywhere and lead home', () async {
      await choose('drinks');
      wait(400);
      controller.openPage(BoardPage.favorites);
      expect(onPage(), ['tea', 'drive']);
      wait(400);
      controller.goBack();
      expect(controller.page, BoardPage.home);
      wait(400);
      controller.showBoard(
        controller.board.withOptions(const BoardOptions(showsRecent: true)),
      );
      controller.openPage(BoardPage.favorites);
      expect(controller.page, BoardPage.home, reason: 'not on this board');
    });

    test('turn, and come back to where they were turned to', () async {
      controller.turnTo(1);
      expect(controller.turnedTo, 1);
      wait(400);
      await choose('drinks');
      expect(controller.turnedTo, 0);
      wait(400);
      controller.goBack();
      expect(controller.turnedTo, 1);
      wait(400);
      controller.turnTo(-1);
      expect(controller.turnedTo, 1);
      controller.turnTo(0);
      expect(controller.turnedTo, 0);
    });

    test('close when their folder is hidden or removed', () async {
      await choose('drinks');
      wait(400);
      await choose('hot');
      controller.showBoard(board.withRemoved('hot'));
      expect(controller.page, const BoardPage.folder('drinks'));
      controller.showBoard(board.withVisibility('drinks', visible: false));
      expect(controller.page, BoardPage.home);
    });

    test('of another board start at its first, also when it is a copy with '
        'the same folders', () async {
      controller.turnTo(1);
      wait(400);
      await choose('drinks');
      final visit = controller.visit;
      controller.showBoard(board.copyWith(id: 'board-2'));
      expect(controller.page, BoardPage.home);
      expect(controller.turnedTo, 0);
      expect(controller.canGoBack, isFalse);
      expect(controller.visit, isNot(visit));
    });
  });

  group('recent choices', () {
    final board = boardOf(
      [
        englishChoice('drinks', inside: [englishChoice('water')]),
        englishChoice('drive'),
        englishChoice('music'),
      ],
      quickAnswers: [englishChoice('stop')],
      options: const BoardOptions(showsRecent: true),
    );

    setUp(() => start(board));

    test('list the latest first, without folders or quick answers', () async {
      for (final id in ['drive', 'music', 'drive', 'stop', 'drinks']) {
        await choose(id);
      }
      wait(400);
      controller.openPage(BoardPage.recent);
      expect(onPage(), ['drive', 'music']);
      expect(recent.saved, {
        'board-1': ['drive', 'music'],
      });
    });

    test('never move while their page is open', () async {
      await choose('drive');
      await choose('music');
      controller.openPage(BoardPage.recent);
      wait(400);
      await choose('drive');
      expect(onPage(), ['music', 'drive']);
      controller.goBack();
      wait(400);
      controller.openPage(BoardPage.recent);
      expect(onPage(), ['drive', 'music']);
    });

    test('are read back after a restart, newer ones first', () async {
      recent.saved['board-1'] = ['water', 'music', 'gone'];
      recent.pendingLoad = Completer();
      final loading = controller.loadRecent();
      await choose('drive');
      recent.pendingLoad!.complete();
      await loading;
      await pumpEventQueue();
      controller.openPage(BoardPage.recent);
      expect(onPage(), ['drive', 'water', 'music']);
      expect(recent.saved['board-1'], ['drive', 'water', 'music', 'gone']);
    });

    test('are kept only while the board shows them', () async {
      await choose('drive');
      controller.showBoard(board.withOptions(const BoardOptions()));
      await pumpEventQueue();
      expect(recent.saved, isEmpty);
      await choose('music');
      expect(recent.saved, isEmpty);
    });

    test('do not remember a choice that was removed', () async {
      await choose('drive');
      await choose('music');
      controller.showBoard(controller.board.withRemoved('drive'));
      await pumpEventQueue();
      expect(recent.saved['board-1'], ['music']);
    });

    group('when a choice gets other words, as an import gives its id to '
        'another choice,', () {
      final other = boardOf([
        englishChoice('drinks', inside: [englishChoice('water')]),
        englishChoice('drive', label: 'Hospital', phrase: 'To the hospital.'),
        englishChoice('music'),
      ], options: const BoardOptions(showsRecent: true));

      test('do not claim that it was chosen', () async {
        await choose('drive');
        await choose('music');
        controller
          ..openPage(BoardPage.recent)
          ..showBoard(other);
        await pumpEventQueue();
        expect(onPage(), ['music']);
        expect(recent.saved['board-1'], ['music']);
      });

      test('do not claim so either when they were off before', () async {
        start(board.withOptions(const BoardOptions()));
        await choose('drive');
        await choose('music');
        controller.showBoard(other);
        await pumpEventQueue();
        controller.openPage(BoardPage.recent);
        expect(onPage(), ['music']);
      });
    });

    test('keep a choice that gets another picture, or words in a second '
        'language', () async {
      await choose('drive');
      controller.showBoard(
        board.withEvery(
          (choice) => choice.copyWith(
            picture: const SymbolPicture('🚙'),
            words: {
              ...choice.words,
              BoardLanguage.vietnamese: const ChoiceWords(
                label: 'Đi chơi',
                phrase: 'Con muốn đi chơi.',
              ),
            },
          ),
        ),
      );
      await pumpEventQueue();
      expect(recent.saved['board-1'], ['drive']);
    });

    test('can be forgotten', () async {
      await choose('drive');
      await controller.forgetRecent();
      expect(recent.saved, isEmpty);
      controller.openPage(BoardPage.recent);
      expect(onPage(), isEmpty);
    });

    test('that cannot be stored never disturb the board', () async {
      recent.error = StateError('io');
      await controller.loadRecent();
      expect(await choose('drive'), isTrue);
    });
  });

  group('a change by the caregiver', () {
    test('keeps the message while its choice is as it was', () async {
      await choose('drive');
      controller.showBoard(controller.board.withMoved('drive', -2));
      expect(chosen(), 'drive');
      controller.showBoard(
        controller.board.withVisibility('food', visible: false),
      );
      expect(chosen(), 'drive');
    });

    for (final (what, change) in <(String, Board Function(Board))>[
      (
        'its words',
        (board) => board.withEdited(
          'drive',
          ChoiceDraft(
            words: const {
              BoardLanguage.english: ChoiceWords(
                label: 'Drive',
                phrase: 'I want to go in the car.',
              ),
            },
            picture: board.byId('drive')!.picture,
            colorId: board.byId('drive')!.colorId,
          ),
        ),
      ),
      ('hiding it', (board) => board.withVisibility('drive', visible: false)),
      ('removing it', (board) => board.withRemoved('drive')),
      (
        'the languages',
        (board) => board.withLanguages(
          const BoardLanguages(
            shown: [BoardLanguage.vietnamese],
            spoken: [BoardLanguage.english],
          ),
        ),
      ),
      ('another board', (board) => board.copyWith(id: 'board-7')),
    ]) {
      test('takes the message away with $what', () async {
        await choose('drive');
        controller.showBoard(change(controller.board));
        expect(controller.message, isNull);
        expect(
          controller.sessionEvents,
          hasLength(1),
          reason: 'it was still communicated',
        );
      });
    }

    test(
      'that takes the message away lets the same be chosen at once',
      () async {
        await choose('drive');
        final board = controller.board;
        controller
          ..showBoard(board.withVisibility('drive', visible: false))
          ..showBoard(board);
        expect(await choose('drive'), isTrue);
        expect(chosen(), 'drive');
      },
    );

    test('of nothing notifies nobody', () {
      controller.showBoard(controller.board);
      expect(notifications, 0);
    });
  });
}
