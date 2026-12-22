import 'package:flutter/material.dart';

import '../../application/board_choices_controller.dart';
import '../../domain/board_choices.dart';
import '../care_bridge_theme.dart';
import '../../l10n/app_localizations.dart';
import '../caregiver_route.dart';
import '../messages.dart';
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
        BoardChoicesProblem.noneVisible => messages.editNoneVisible,
        BoardChoicesProblem.tooMany => messages.editTooMany(
          BoardLimits.maxChoices,
        ),
        BoardChoicesProblem.unknownChoice => messages.editUnknownChoice,
        _ => messages.editNotAllowed,
      };
  }
}

bool _isProblem(BoardEditResult? result) =>
    result != null && result.outcome != BoardEditOutcome.saved;

/// Every choice on the board, shown or hidden, in board order. Each opens
/// its own page; nothing here moves or changes on a single tap.
class ChoicesEditorScreen extends StatelessWidget {
  const ChoicesEditorScreen({required this.choices, super.key});
  final BoardChoicesController choices;

  Future<void> _open(BuildContext context, String id) async {
    choices.clearResult();
    await Navigator.of(context).push(
      caregiverRoute<void>(
        context,
        (context) => ChoiceDetailScreen(choices: choices, choiceId: id),
      ),
    );
  }

  Future<void> _add(BuildContext context) async {
    choices.clearResult();
    await Navigator.of(context).push(
      caregiverRoute<void>(
        context,
        (context) => ChoiceFormScreen(choices: choices),
      ),
    );
  }

  Future<void> _restore(BuildContext context) async {
    final messages = context.messages;
    final added = choices.board.choices
        .where((choice) => BoardChoices.original.byId(choice.id) == null)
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
    if (confirmed) await choices.restoreOriginal();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: choices,
    builder: (context, _) {
      final messages = context.messages;
      final board = choices.board.choices;
      // Buttons stay enabled while a change saves, so keyboard and switch
      // focus is never lost; a request made meanwhile is ignored.
      final ready = choices.isLoaded;
      final message = boardEditMessage(messages, choices.lastResult);
      return CaregiverScaffold(
        title: messages.choicesTitle,
        listKey: const Key('choices-editor-list'),
        status: message == null
            ? null
            : CaregiverStatus(
                key: const Key('choices-status'),
                message: message,
                isProblem: _isProblem(choices.lastResult),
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
          if (choices.loadFailed) ...[
            const SizedBox(height: 12),
            Text(
              messages.choicesLoadProblem,
              key: const Key('choices-load-problem'),
              style: caregiverBodyStyle(context)
                  .copyWith(fontWeight: FontWeight.w700),
            ),
          ],
          const SizedBox(height: 16),
          for (var i = 0; i < board.length; i++) ...[
            _ChoiceRow(
              choice: board[i],
              position: i + 1,
              count: board.length,
              onOpen: ready ? () => _open(context, board[i].id) : null,
            ),
            const SizedBox(height: 12),
          ],
          const SizedBox(height: 12),
          CaregiverButton(
            key: const Key('choices-add'),
            icon: Icons.add_rounded,
            label: messages.choicesAdd,
            onPressed: ready && !choices.board.isFull
                ? () => _add(context)
                : null,
          ),
          if (choices.board.isFull) ...[
            const SizedBox(height: 8),
            Text(
              messages.choicesFull(BoardLimits.maxChoices),
              key: const Key('choices-full'),
              style: caregiverBodyStyle(context),
            ),
          ],
          const SizedBox(height: 32),
          CaregiverButton(
            key: const Key('choices-restore-original'),
            icon: Icons.settings_backup_restore_rounded,
            label: messages.choicesRestoreOriginal,
            onPressed: ready ? () => _restore(context) : null,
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
    required this.position,
    required this.count,
    required this.onOpen,
  });
  final BoardChoice choice;
  final int position;
  final int count;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final messages = context.messages;
    final palette = CareBridgePalette.of(context);
    final shown = choice.isVisible;
    return Semantics(
      button: true,
      enabled: onOpen != null,
      label: messages.choiceRow(
        choice.label,
        _asSentence(choice.spokenPhrase),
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
                        Text(choice.label, style: caregiverTitleStyle(context)),
                        Text(
                          choice.spokenPhrase,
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

/// [text] ending in a full stop unless it already ends a sentence, so it
/// is read with a natural pause.
String _asSentence(String text) =>
    RegExp(r'[.!?。！？]$').hasMatch(text) ? text : '$text.';

/// A choice's picture on its color, as on the board.
class ChoiceSwatch extends StatelessWidget {
  const ChoiceSwatch({required this.choice, required this.size, super.key});
  final BoardChoice choice;
  final double size;

  @override
  Widget build(BuildContext context) {
    final palette = CareBridgePalette.of(context);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: choice.colorOption.color,
        borderRadius: BorderRadius.circular(size * 0.22),
        border: Border.all(
          color: palette.isHighContrast ? palette.outline : palette.idleBorder,
          width: palette.idleBorderWidth,
        ),
      ),
      child: Icon(
        choice.iconOption.icon,
        color: palette.outline,
        size: size * 0.6,
      ),
    );
  }
}
