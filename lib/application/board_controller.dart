import 'dart:async';

import 'package:flutter/foundation.dart';

import '../domain/board/board.dart';
import '../domain/board/board_choice.dart';
import '../domain/board/board_language.dart';
import '../domain/board/board_page.dart';
import '../domain/communication_event.dart';
import '../domain/preferences/preferences.dart';
import '../services/recent_choices_store.dart';
import '../services/speech_service.dart';
import '../services/tactile_feedback.dart';

/// What was communicated last, exactly as it was when it was chosen.
@immutable
class BoardMessage {
  const BoardMessage({required this.choice, required this.languages});
  final BoardChoice choice;
  final BoardLanguages languages;

  /// The languages the message is shown in, in order.
  List<BoardLanguage> get shownIn => choice.languagesFor(languages.shown);

  /// Whether the choice is still on [board] as it was: the same words and
  /// picture, though perhaps in another place.
  bool isStillOn(Board board) {
    final now = board.byId(choice.id);
    return now != null &&
        board.isShown(choice.id) &&
        board.languages == languages &&
        now.isSpoken &&
        mapEquals(now.words, choice.words) &&
        now.picture == choice.picture &&
        now.colorId == choice.colorId;
  }
}

/// A page that is open. [visit] tells one time it was opened from another.
typedef _OpenPage = ({BoardPage page, int turnedTo, int visit});

/// The communicator's side of the app: what was chosen, which page is open,
/// and whether it is being said.
class BoardController extends ChangeNotifier {
  BoardController({
    required this.speechService,
    required Board board,
    this.tactileFeedback,
    this.recentStore,
    this.preferences = _standardPreferences,
    DateTime Function()? now,
  }) : // The board changes, so its field is private and named by the getter.
       // ignore: prefer_initializing_formals
       _board = board,
       _now = now ?? DateTime.now;

  static Preferences _standardPreferences() => Preferences.standard;

  final SpeechService speechService;
  final TactileFeedback? tactileFeedback;

  /// Null keeps recent choices in memory only.
  final RecentChoicesStore? recentStore;
  final DateTime Function() _now;

  static const maxRecent = 12;

  /// How long after a page opens nothing on it can be chosen, so the second
  /// tap of a double tap never lands on whatever appeared there.
  static const pageSettleTime = Duration(milliseconds: 400);

  /// The preferences as they are now, read at every choice.
  final Preferences Function() preferences;

  Board _board;
  BoardMessage? _message;
  bool _isSpeaking = false;
  int _speechRequest = 0;
  String? _lastActivatedChoiceId;
  DateTime? _lastActivatedAt;
  DateTime? _pageOpenedAt;
  bool _isDisposed = false;
  final List<CommunicationEvent> _sessionEvents = [];

  /// From the home page to the one shown.
  List<_OpenPage> _path = const [(page: BoardPage.home, turnedTo: 0, visit: 0)];
  int _visits = 0;
  List<String> _recentIds = const [];

  /// The recent choices as they were when their page was opened, so
  /// choosing one never moves the others under a finger.
  List<String> _openRecentIds = const [];
  Future<void>? _recentLoading;

  Board get board => _board;

  /// What was communicated last. Null before the first choice, and after it
  /// is cleared or changed by a caregiver.
  BoardMessage? get message => _message;
  bool get isSpeaking => _isSpeaking;

  /// What was chosen since CareBridge opened. It is never saved.
  List<CommunicationEvent> get sessionEvents =>
      List.unmodifiable(_sessionEvents);

  void forgetSession() => _sessionEvents.clear();

  BoardPage get page => _path.last.page;

  /// Which group of choices the page is turned to, from 0.
  int get turnedTo => _path.last.turnedTo;

  /// Goes with the open page as long as it can be gone back to. Opening the
  /// same page again is another visit.
  int get visit => _path.last.visit;
  bool get canGoBack => _path.length > 1;

  /// Whether the page only just opened, so that nothing on it counts yet.
  bool get isSettling => _isWithin(pageSettleTime, since: _pageOpenedAt);

  /// The places on the open page, in order. Null is an empty place.
  List<BoardChoice?> get slots =>
      page.slotsOn(_board, recentIds: _openRecentIds);

  /// Chooses [choice]: shows and says its phrase, and opens its folder when
  /// it has one. Returns false when it is hidden or counts as an accident.
  Future<bool> activate(BoardChoice choice) async {
    if (_isDisposed || !choice.isVisible) return false;
    final Preferences(:sound, :touch) = preferences();
    final isRepeat =
        choice.id == _lastActivatedChoiceId &&
        _isWithin(touch.repeatPause.duration, since: _lastActivatedAt);
    // The quick answers are in the same place on every page.
    final isTooEarly =
        isSettling && _board.placeOf(choice.id) != BoardPlace.quickAnswers;
    if (isRepeat || isTooEarly) return false;

    final activatedAt = _now();
    _lastActivatedChoiceId = choice.id;
    _lastActivatedAt = activatedAt;
    if (choice.isSpoken) _communicate(choice, activatedAt);
    if (choice.opensFolder) _open(BoardPage.folder(choice.id));
    final isSaid = choice.isSpoken && sound.speaks;
    if (isSaid) _isSpeaking = true;
    notifyListeners();
    if (sound.vibrates) unawaited(_acknowledge());
    if (isSaid) await _say(phrasesOf(choice), sound);
    return true;
  }

  /// Only elapsed time counts: a clock that moved backwards (for example an
  /// automatic time correction) never blocks anything.
  bool _isWithin(Duration window, {required DateTime? since}) {
    if (since == null) return false;
    final elapsed = _now().difference(since);
    return !elapsed.isNegative && elapsed < window;
  }

  void _communicate(BoardChoice choice, DateTime at) {
    _message = BoardMessage(choice: choice, languages: _board.languages);
    _sessionEvents.add(
      CommunicationEvent(
        choiceId: choice.id,
        phrase: phrasesOf(choice).first.text,
        occurredAt: at,
      ),
    );
    if (choice.opensFolder ||
        _board.placeOf(choice.id) == BoardPlace.quickAnswers) {
      return;
    }
    _recentIds = List.unmodifiable(
      [
        choice.id,
        for (final id in _recentIds)
          if (id != choice.id) id,
      ].take(maxRecent),
    );
    if (_board.options.showsRecent) unawaited(_saveRecent());
  }

  /// What choosing [choice] says, in the languages the board speaks.
  List<SpokenPhrase> phrasesOf(BoardChoice choice) => [
    for (final language in choice.languagesFor(_board.languages.spoken))
      SpokenPhrase(
        choice.words[language]!.phrase,
        language,
        recording: choice.words[language]!.recording,
      ),
  ];

  Future<void> _say(List<SpokenPhrase> phrases, SoundPreferences sound) async {
    final request = ++_speechRequest;
    try {
      await speechService.speak(phrases, sound: sound);
    } catch (_) {
      // Speech is an enhancement. Visual communication remains successful
      // when a voice is unavailable or fails.
    }
    if (request == _speechRequest) _endSpeaking();
  }

  void _endSpeaking() {
    if (!_isSpeaking) return;
    _isSpeaking = false;
    if (!_isDisposed) notifyListeners();
  }

  Future<void> _acknowledge() async {
    try {
      await tactileFeedback?.acknowledge();
    } catch (_) {
      // Tactile feedback is supplementary and never affects communication.
    }
  }

  /// Interrupts speech without changing what was communicated.
  ///
  /// Also called when the board is left (the app is hidden or another screen
  /// opens). It ends the time in which a repeat counts as an accident, so
  /// the first choice after coming back is always treated as deliberate.
  Future<void> stopSpeech() async {
    _forgetLastActivation();
    _speechRequest++;
    _endSpeaking();
    try {
      await speechService.stop();
    } catch (_) {}
  }

  /// Takes the message back: nothing is shown or said any more.
  Future<void> clearMessage() async {
    if (_isDisposed) return;
    _message = null;
    _isSpeaking = false;
    notifyListeners();
    await stopSpeech();
  }

  void _forgetLastActivation() {
    _lastActivatedChoiceId = null;
    _lastActivatedAt = null;
  }

  // Pages.

  /// Gives the communicator a moment to see that other choices are shown.
  void settle() => _pageOpenedAt = _now();

  void _open(BoardPage page) {
    _path = [..._path, (page: page, turnedTo: 0, visit: ++_visits)];
    settle();
  }

  /// Another page is shown because the communicator asked for it, so
  /// choosing the same as before is no accident.
  void _moveOn() {
    settle();
    _forgetLastActivation();
    notifyListeners();
  }

  /// Opens the favorites or recent page from wherever the communicator is;
  /// going back from there leads home.
  void openPage(BoardPage page) {
    if (_isDisposed || isSettling) return;
    if (page == this.page || !page.isOpenOn(_board)) return;
    if (page == BoardPage.recent) _openRecentIds = _recentIds;
    _path = [_path.first];
    _open(page);
    _moveOn();
  }

  /// Goes to the page this one was opened from.
  void goBack() {
    if (_isDisposed || isSettling || !canGoBack) return;
    _path = _path.sublist(0, _path.length - 1);
    _moveOn();
  }

  /// Turns the open page to another group of its choices.
  void turnTo(int index) {
    if (_isDisposed || isSettling || index == turnedTo || index < 0) return;
    _path = [
      ..._path.take(_path.length - 1),
      (page: page, turnedTo: index, visit: visit),
    ];
    _moveOn();
  }

  // Changes by the caregiver.

  /// Shows [board] from now on. What was communicated stays only while its
  /// choice is still shown exactly as it was, so the message never shows
  /// words or a picture that were not the ones communicated. The recent
  /// choices saved for it are read when [recentIsReady].
  void showBoard(Board board, {Future<void>? recentIsReady}) {
    if (_isDisposed || board == _board) return;
    final before = _board;
    final recentBefore = _recentIds.length;
    _board = board;
    if (_message case final message?
        when board.id != before.id || !message.isStillOn(board)) {
      _message = null;
      _forgetLastActivation();
    }
    if (board.id != before.id) {
      _path = [(page: BoardPage.home, turnedTo: 0, visit: ++_visits)];
      _recentIds = _openRecentIds = const [];
    } else {
      final open = _path
          .takeWhile((open) => open.page.isOpenOn(board))
          .toList();
      if (open.length < _path.length) _path = open;
      bool isStillOn(String id) => board.stillHas(id, since: before);
      _recentIds = List.unmodifiable(_recentIds.where(isStillOn));
      _openRecentIds = List.unmodifiable(_openRecentIds.where(isStillOn));
    }
    notifyListeners();
    if (board.id != before.id || !before.options.showsRecent) {
      unawaited(loadRecent(when: recentIsReady));
    } else if (!board.options.showsRecent) {
      unawaited(forgetRecent());
    } else if (_recentIds.length < recentBefore) {
      unawaited(_saveRecent());
    }
  }

  // Recent choices.

  /// Reads the recent choices of the board in use. Ones made meanwhile are
  /// newer and stay first.
  Future<void> loadRecent({Future<void>? when}) =>
      _recentLoading = _loadRecent(when);

  Future<void> _loadRecent(Future<void>? isReady) async {
    if (!_board.options.showsRecent) return;
    final boardId = _board.id;
    try {
      await isReady;
      final saved = await recentStore?.load(boardId) ?? const [];
      if (_isDisposed || _board.id != boardId) return;
      _recentIds = List.unmodifiable({..._recentIds, ...saved}.take(maxRecent));
    } catch (_) {
      // Recent choices are a convenience; the board works without them.
    }
  }

  Future<void> forgetRecent() async {
    _recentIds = _openRecentIds = const [];
    if (!_isDisposed) notifyListeners();
    await _saveRecent();
  }

  Future<void> _saveRecent() async {
    final boardId = _board.id;
    // Saving before the earlier ones are read would lose them.
    await _recentLoading;
    if (_board.id != boardId) return;
    try {
      await recentStore?.save(boardId, _recentIds);
    } catch (_) {}
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}
