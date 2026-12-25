import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';

import '../../application/board_library_controller.dart';
import '../../application/care_bridge.dart';
import '../../domain/board/board.dart';
import '../../domain/board/board_choice.dart';
import '../../domain/vocabulary/ready_made_choices.dart';
import '../../l10n/app_localizations.dart';
import '../caregiver_route.dart';
import '../messages.dart';
import '../widgets/board_edit_status.dart';
import '../widgets/caregiver_widgets.dart';
import '../widgets/choice_picture.dart';
import '../widgets/fitted_text.dart';
import '../widgets/missing_page.dart';
import 'choice_text.dart';
import 'edit_news.dart';
import 'picture_row.dart';

/// Suggested choices by topic. Pressing one only marks it; every marked one
/// is then added to [place] at once.
class ReadyMadeChoicesScreen extends StatefulWidget {
  const ReadyMadeChoicesScreen({
    required this.app,
    required this.boardId,
    required this.place,
    super.key,
  });
  final CareBridge app;
  final String boardId;
  final BoardPlace place;

  @override
  State<ReadyMadeChoicesScreen> createState() => _ReadyMadeChoicesScreenState();
}

class _ReadyMadeChoicesScreenState extends State<ReadyMadeChoicesScreen>
    with ClosingEdit {
  /// Whether each suggestion is marked. A row listens only to its own mark,
  /// so marking is immediate however long the page is.
  final _marks = {
    for (final choice in ReadyMadeChoices.all) choice.id: ValueNotifier(false),
  };
  late final _anyMark = Listenable.merge(_marks.values);
  final _topicButtons = FocusNode(skipTraversal: true);
  final _topics = {
    for (final topic in VocabularyTopic.values)
      topic: FocusNode(skipTraversal: true),
  };

  @override
  BoardLibraryController get library => widget.app.library;

  /// How many are marked.
  int get _count => _marks.values.where((mark) => mark.value).length;

  @override
  void dispose() {
    for (final mark in _marks.values) {
      mark.dispose();
    }
    _topicButtons.dispose();
    for (final topic in _topics.values) {
      topic.dispose();
    }
    super.dispose();
  }

  void _mark(ValueNotifier<bool> mark) {
    // What went wrong before is no longer what matters.
    library.clearResult();
    mark.value = !mark.value;
  }

  /// Shows [part] of the page from its top, and lets a keyboard and a screen
  /// reader go on from there too.
  void _goTo(FocusNode part) {
    Scrollable.ensureVisible(part.context!);
    part.requestFocus();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      part.traversalDescendants.first.context!
          .findRenderObject()!
          .sendSemanticsEvent(const FocusSemanticEvent());
    });
  }

  Future<void> _add() => editAndClose(
    widget.boardId,
    (board) => [
      for (final choice in ReadyMadeChoices.all)
        if (_marks[choice.id]!.value) choice.toChoice(board.vietnameseSelf),
    ].fold(board, (board, choice) => board.withInserted(widget.place, choice)),
    context.messages.readyAdded(_count),
  );

  Future<void> _leave() async {
    final messages = context.messages;
    final leave = await confirmCaregiverAction(
      context,
      dialogKey: const Key('ready-leave-confirmation'),
      title: messages.readyLeaveTitle,
      message: messages.readyLeaveBody(_count),
      cancelLabel: messages.readyLeaveCancel,
      confirmLabel: messages.readyLeaveConfirm,
      cancelKey: const Key('ready-leave-cancel'),
      confirmKey: const Key('ready-leave-confirm'),
    );
    if (leave && mounted) closePage<void>(context);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _anyMark,
    builder: (context, page) => PopScope(
      canPop: _count == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !isClosing) _leave();
      },
      child: page!,
    ),
    child: ListenableBuilder(
      listenable: library,
      builder: (context, _) {
        final messages = context.messages;
        final board = shown.byId(widget.boardId);
        if (board == null || board.choicesIn(widget.place) == null) {
          return MissingPage(
            library: library,
            name: 'ready',
            title: messages.readyTitle,
            message: board == null
                ? messages.boardGone
                : messages.folderMissing,
          );
        }
        return _page(messages, board);
      },
    ),
  );

  Widget _page(AppLocalizations messages, Board board) {
    final choices = {
      for (final MapEntry(key: topic, value: suggestions)
          in ReadyMadeChoices.byTopic.entries)
        topic: [
          for (final choice in suggestions)
            choice.toChoice(board.vietnameseSelf),
        ],
    };
    final alreadyHere = board.alreadyHere(choices.values.expand((all) => all));
    return CaregiverScaffold(
      title: messages.readyTitle,
      listKey: const Key('ready-list'),
      status: ListenableBuilder(
        listenable: _anyMark,
        builder: (context, _) => _AddBar(
          library: library,
          count: _count,
          room: board.roomIn(widget.place),
          onAdd: _add,
        ),
      ),
      children: [
        // One column, so that every topic has its place on the page before it
        // is scrolled to.
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              messages.readyIntro(
                ChoiceText(messages, board).title(widget.place),
              ),
              style: caregiverBodyStyle(context),
            ),
            const SizedBox(height: 24),
            Focus(
              focusNode: _topicButtons,
              includeSemantics: false,
              child: CaregiverSection(
                title: messages.readyTopics,
                children: [
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      for (final topic in choices.keys)
                        CaregiverSmallButton(
                          key: Key('ready-go-${topic.name}'),
                          icon: _iconOf(topic),
                          label: _nameOf(messages, topic),
                          onPressed: () => _goTo(_topics[topic]!),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            for (final MapEntry(key: topic, value: suggestions)
                in choices.entries) ...[
              const SizedBox(height: 32),
              Focus(
                focusNode: _topics[topic],
                includeSemantics: false,
                child: CaregiverSection(
                  key: Key('ready-topic-${topic.name}'),
                  title: _nameOf(messages, topic),
                  children: [
                    for (final choice in suggestions)
                      ValueListenableBuilder(
                        key: Key('ready-${choice.id}'),
                        valueListenable: _marks[choice.id]!,
                        builder: (context, isMarked, _) => _ReadyMadeRow(
                          board: board,
                          choice: choice,
                          isAlreadyHere: alreadyHere.contains(choice.id),
                          isMarked: isMarked,
                          onPressed: () => _mark(_marks[choice.id]!),
                        ),
                      ),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: CaregiverSmallButton(
                        key: Key('ready-back-${topic.name}'),
                        icon: Icons.vertical_align_top_rounded,
                        label: messages.readyBackToTopics,
                        onPressed: () => _goTo(_topicButtons),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  static String _nameOf(AppLocalizations messages, VocabularyTopic topic) =>
      switch (topic) {
        VocabularyTopic.answers => messages.readyAnswers,
        VocabularyTopic.needs => messages.readyNeeds,
        VocabularyTopic.food => messages.readyFood,
        VocabularyTopic.drinks => messages.readyDrinks,
        VocabularyTopic.activities => messages.readyActivities,
        VocabularyTopic.comfort => messages.readyComfort,
        VocabularyTopic.feelings => messages.readyFeelings,
        VocabularyTopic.preferences => messages.readyPreferences,
        VocabularyTopic.people => messages.readyPeople,
      };

  static IconData _iconOf(VocabularyTopic topic) => switch (topic) {
    VocabularyTopic.answers => Icons.question_answer_rounded,
    VocabularyTopic.needs => Icons.bathtub_rounded,
    VocabularyTopic.food => Icons.restaurant_rounded,
    VocabularyTopic.drinks => Icons.local_drink_rounded,
    VocabularyTopic.activities => Icons.toys_rounded,
    VocabularyTopic.comfort => Icons.spa_rounded,
    VocabularyTopic.feelings => Icons.mood_rounded,
    VocabularyTopic.preferences => Icons.thumb_up_rounded,
    VocabularyTopic.people => Icons.people_rounded,
  };
}

/// One suggestion. Whether it is marked shows in words and in the shape of
/// its box, and takes the same room either way.
class _ReadyMadeRow extends StatelessWidget {
  const _ReadyMadeRow({
    required this.board,
    required this.choice,
    required this.isAlreadyHere,
    required this.isMarked,
    required this.onPressed,
  });
  final Board board;
  final BoardChoice choice;
  final bool isAlreadyHere;
  final bool isMarked;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final messages = context.messages;
    final text = ChoiceText(messages, board);
    final body = caregiverBodyStyle(context);
    final label = text.labels(choice);
    final phrase = text.phrases(choice);
    return PictureRow(
      picture: ChoiceSwatch(choice: choice, size: PictureRow.pictureSize),
      title: label,
      trailing: isMarked
          ? Icons.check_box_rounded
          : Icons.check_box_outline_blank_rounded,
      semanticLabel: [
        label,
        messages.choiceSays(phrase),
        if (isAlreadyHere) messages.readyAlreadyHere,
      ].map(asSentence).join(' '),
      isChecked: isMarked,
      semanticValue: isMarked ? messages.readyMarked : messages.readyNotMarked,
      semanticHint: isMarked ? messages.readyUnmark : messages.readyMark,
      onPressed: onPressed,
      details: [
        Text(phrase, style: body),
        if (isAlreadyHere) Text(messages.readyAlreadyHere, style: body),
        IndexedStack(
          index: isMarked ? 1 : 0,
          children: [
            Text(messages.readyNotMarked, style: body),
            Text(
              messages.readyMarked,
              style: body.copyWith(fontWeight: FontWeight.w800),
            ),
          ],
        ),
      ],
    );
  }
}

/// The button that adds what is marked, always in the same place, below how
/// much room there is or why it cannot.
class _AddBar extends StatelessWidget {
  const _AddBar({
    required this.library,
    required this.count,
    required this.room,
    required this.onAdd,
  });
  final BoardLibraryController library;

  /// How many choices are marked.
  final int count;
  final int room;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final messages = context.messages;
    final failed = switch (library.lastResult) {
      final result? when !result.isSaved => boardEditMessage(messages, result),
      _ => null,
    };
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        if (failed != null)
          CaregiverStatus(
            key: const Key('ready-status'),
            message: failed,
            isProblem: true,
          )
        else
          _Room(count: count, room: room),
        CaregiverButton(
          key: const Key('ready-add'),
          icon: Icons.add_rounded,
          label: messages.readyAdd(count),
          filled: true,
          onPressed: count > 0 && count <= room ? onAdd : null,
        ),
      ],
    );
  }
}

/// Whether what is marked fits, on one line so that marking a choice never
/// changes how much of the page is in view.
class _Room extends StatelessWidget {
  const _Room({required this.count, required this.room});
  final int count;
  final int room;

  @override
  Widget build(BuildContext context) {
    final messages = context.messages;
    final isTooMany = count > room;
    final text = isTooMany
        ? messages.readyTooMany(count - room, room)
        : messages.readyRoom(room);
    final style = caregiverBodyStyle(context);
    return Semantics(
      key: const Key('ready-room'),
      container: true,
      liveRegion: isTooMany,
      label: text,
      excludeSemantics: true,
      child: SizedBox(
        height: MediaQuery.textScalerOf(context).scale(28),
        child: Row(
          children: [
            if (isTooMany) ...[
              Icon(Icons.error_rounded, color: style.color, size: 28),
              const SizedBox(width: 8),
            ],
            Expanded(
              child: FittedText(
                text,
                maxLines: 1,
                minFontSize: 18,
                textAlign: TextAlign.start,
                style: isTooMany
                    ? style.copyWith(fontWeight: FontWeight.w800)
                    : style,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
