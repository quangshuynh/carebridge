import 'package:flutter/material.dart';

import '../../application/board_library_controller.dart';
import '../../application/care_bridge.dart';
import '../../domain/board/board.dart';
import '../../domain/board/board_choice.dart';
import '../../domain/board/board_language.dart';
import '../../domain/board/board_problem.dart';
import '../../domain/board/board_text.dart';
import '../../domain/vocabulary/ready_made_boards.dart';
import '../../l10n/app_localizations.dart';
import '../../services/board_library_store.dart';
import '../care_bridge_theme.dart';
import '../caregiver_route.dart';
import '../messages.dart';
import '../widgets/choice_picture.dart';
import '../widgets/choice_words.dart';
import 'caregiver_widgets.dart';
import 'choice_detail_screen.dart';
import 'choice_form_screen.dart';

/// What the caregiver is told after a change. Null when nothing is said.
String? boardEditMessage(AppLocalizations messages, BoardEditResult? result) {
  switch (result?.outcome) {
    case null || BoardEditOutcome.ignored:
      return null;
    case BoardEditOutcome.saved:
      return messages.editSaved;
    case BoardEditOutcome.saveFailed:
      return messages.editSaveFailed;
    case BoardEditOutcome.rejected:
      return switch (result!.problem) {
        BoardProblem.noneVisible => messages.editNoneVisible,
        BoardProblem.tooMany => messages.editTooMany(
          BoardLimits.maxChoicesInPlace,
        ),
        BoardProblem.unknownChoice => messages.editUnknownChoice,
        _ => messages.editNotAllowed,
      };
  }
}

bool _isProblem(BoardEditResult? result) =>
    result != null && result.outcome != BoardEditOutcome.saved;

/// Every choice on a board, shown or hidden, in board order. Each opens
/// its own page; nothing here moves or changes on a single tap.
class ChoicesEditorScreen extends StatelessWidget {
  const ChoicesEditorScreen({
    required this.app,
    required this.boardId,
    super.key,
  });
  final CareBridge app;
  final String boardId;

  BoardLibraryController get _library => app.library;

  Future<void> _open(BuildContext context, String id) async {
    _library.clearResult();
    await Navigator.of(context).push(
      caregiverRoute<void>(
        context,
        (context) =>
            ChoiceDetailScreen(app: app, boardId: boardId, choiceId: id),
      ),
    );
  }

  Future<void> _add(BuildContext context) async {
    _library.clearResult();
    await Navigator.of(context).push(
      caregiverRoute<void>(
        context,
        (context) => ChoiceFormScreen(
          app: app,
          boardId: boardId,
          place: BoardPlace.home,
        ),
      ),
    );
  }

  Future<void> _restore(BuildContext context, Board board) async {
    final messages = context.messages;
    final added = board.everyChoice
        .where((choice) => !ReadyMadeBoards.originalIds.contains(choice.id))
        .length;
    final confirmed = await confirmCaregiverAction(
      context,
      dialogKey: const Key('restore-original-confirmation'),
      title: messages.restoreTitle,
      message: messages.restoreBody(added),
      cancelLabel: messages.restoreCancel,
      confirmLabel: messages.restoreConfirm,
      cancelKey: const Key('restore-original-cancel'),
      confirmKey: const Key('restore-original-confirm'),
    );
    if (!confirmed) return;
    await _library.edit(
      boardId,
      (board) => board.copyWith(
        choices: ReadyMadeBoards.originalChoices(board.vietnameseSelf),
        quickAnswers: const [],
        favoriteIds: const [],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _library,
    builder: (context, _) {
      final messages = context.messages;
      final board = _library.library.byId(boardId) ?? _library.active;
      final choices = board.choices;
      final isFull = choices.length >= BoardLimits.maxChoicesInPlace;
      // Buttons stay enabled while a change saves, so keyboard and switch
      // focus is never lost; a request made meanwhile is ignored.
      final ready = _library.isLoaded;
      final message = boardEditMessage(messages, _library.lastResult);
      return CaregiverScaffold(
        title: messages.choicesTitle,
        listKey: const Key('choices-editor-list'),
        status: message == null
            ? null
            : CaregiverStatus(
                key: const Key('choices-status'),
                message: message,
                isProblem: _isProblem(_library.lastResult),
              ),
        children: [
          CaregiverButton(
            key: const Key('choices-back-to-board'),
            icon: Icons.arrow_back_rounded,
            label: messages.backToBoard,
            filled: true,
            onPressed: () => goBackToBoard(context),
          ),
          const SizedBox(height: 16),
          Text(messages.choicesIntro, style: caregiverBodyStyle(context)),
          if (_library.condition != LibraryCondition.fine) ...[
            const SizedBox(height: 12),
            Text(
              messages.choicesLoadProblem,
              key: const Key('choices-load-problem'),
              style: caregiverBodyStyle(context)
                  .copyWith(fontWeight: FontWeight.w700),
            ),
          ],
          const SizedBox(height: 16),
          for (var i = 0; i < choices.length; i++) ...[
            _ChoiceRow(
              choice: choices[i],
              languages: board.languages,
              position: i + 1,
              count: choices.length,
              onOpen: ready ? () => _open(context, choices[i].id) : null,
            ),
            const SizedBox(height: 12),
          ],
          const SizedBox(height: 12),
          CaregiverButton(
            key: const Key('choices-add'),
            icon: Icons.add_rounded,
            label: messages.choicesAdd,
            onPressed: ready && !isFull ? () => _add(context) : null,
          ),
          if (isFull) ...[
            const SizedBox(height: 8),
            Text(
              messages.choicesFull(BoardLimits.maxChoicesInPlace),
              key: const Key('choices-full'),
              style: caregiverBodyStyle(context),
            ),
          ],
          const SizedBox(height: 32),
          CaregiverButton(
            key: const Key('choices-restore-original'),
            icon: Icons.settings_backup_restore_rounded,
            label: messages.choicesRestoreOriginal,
            onPressed: ready ? () => _restore(context, board) : null,
          ),
        ],
      );
    },
  );
}

/// One choice as a large button: its picture, words, and whether it is
/// shown, read by screen readers as one sentence.
class _ChoiceRow extends StatelessWidget {
  const _ChoiceRow({
    required this.choice,
    required this.languages,
    required this.position,
    required this.count,
    required this.onOpen,
  });
  final BoardChoice choice;
  final BoardLanguages languages;
  final int position;
  final int count;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final messages = context.messages;
    final palette = CareBridgePalette.of(context);
    final shown = choice.isVisible;
    final label = labelsText(choice, languages);
    final phrase = phrasesText(choice, languages);
    return Semantics(
      button: true,
      enabled: onOpen != null,
      label: messages.choiceRow(
        label,
        _asSentence(phrase),
        shown ? messages.choiceShown : messages.choiceHidden,
        position,
        count,
      ),
      onTapHint: messages.choiceRowHint,
      onTap: onOpen,
      excludeSemantics: true,
      child: Material(
        color: palette.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: palette.isHighContrast
                ? palette.outline
                : palette.idleBorder,
            width: palette.idleBorderWidth,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: Key('choices-row-${choice.id}'),
          onTap: onOpen,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 96),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  ChoiceSwatch(choice: choice, size: 72),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(label, style: caregiverTitleStyle(context)),
                        Text(
                          phrase,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: caregiverBodyStyle(context),
                        ),
                        if (!shown)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.visibility_off_rounded,
                                  color: palette.ink,
                                  size: 24,
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    messages.choiceHiddenBadge,
                                    key: Key('choices-hidden-${choice.id}'),
                                    style: caregiverBodyStyle(context)
                                        .copyWith(fontWeight: FontWeight.w800),
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: palette.ink,
                    size: 36,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// What a card shows, in every language it is shown in.
String labelsText(BoardChoice choice, BoardLanguages languages) =>
    [for (final (_, label) in wordsIn(choice, languages.shown, labelOf)) label]
        .join(' · ');

/// What a choice says, in every language it is said in.
String phrasesText(BoardChoice choice, BoardLanguages languages) => [
  for (final (_, phrase) in wordsIn(choice, languages.spoken, phraseOf)) phrase,
].join(' ');

/// [text] ending in a full stop unless it already ends a sentence, so it
/// is read with a natural pause.
String _asSentence(String text) =>
    RegExp(r'[.!?。！？]$').hasMatch(text) ? text : '$text.';
