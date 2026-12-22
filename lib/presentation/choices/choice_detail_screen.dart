import 'package:flutter/material.dart';

import '../../application/board_library_controller.dart';
import '../../application/care_bridge.dart';
import '../caregiver_route.dart';
import '../messages.dart';
import '../widgets/communication_choice_card.dart';
import 'caregiver_widgets.dart';
import 'choice_form_screen.dart';
import 'choices_editor_screen.dart';

/// One choice: a preview, then buttons that stay in the same place however
/// often they are used, so moving a choice never moves the button under the
/// caregiver's finger. What changed is described below the buttons.
class ChoiceDetailScreen extends StatelessWidget {
  const ChoiceDetailScreen({
    required this.app,
    required this.boardId,
    required this.choiceId,
    super.key,
  });
  final CareBridge app;
  final String boardId;
  final String choiceId;

  static const previewSize = 180.0;

  BoardLibraryController get _library => app.library;

  Future<void> _edit(BuildContext context) async {
    final board = _library.library.byId(boardId);
    final choice = board?.byId(choiceId);
    if (choice == null) return;
    _library.clearResult();
    await Navigator.of(context).push(
      caregiverRoute<void>(
        context,
        (context) => ChoiceFormScreen(
          app: app,
          boardId: boardId,
          place: board!.placeOf(choiceId)!,
          editing: choice,
        ),
      ),
    );
  }

  Future<void> _move(int offset) =>
      _library.edit(boardId, (board) => board.withMoved(choiceId, offset));

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _library,
    builder: (context, _) {
      final messages = context.messages;
      final board = _library.library.byId(boardId);
      final place = board?.placeOf(choiceId);
      final body = caregiverBodyStyle(context);
      if (board == null || place == null) {
        return CaregiverScaffold(
          title: messages.choiceTitle,
          children: [
            Text(
              messages.choiceMissing,
              key: const Key('choice-missing'),
              style: body,
            ),
            const SizedBox(height: 16),
            CaregiverButton(
              key: const Key('choice-back-to-board'),
              icon: Icons.arrow_back_rounded,
              label: messages.backToBoard,
              filled: true,
              onPressed: () => goBackToBoard(context),
            ),
          ],
        );
      }
      // Buttons stay enabled while a change saves, so keyboard and switch
      // focus is never lost; a request made meanwhile is ignored.
      final ready = _library.isLoaded;
      final choice = board.byId(choiceId)!;
      final neighbors = board.choicesIn(place)!;
      final index = neighbors.indexOf(choice);
      final shown = choice.isVisible;
      final position = messages.choicePlace(
        index + 1,
        neighbors.length,
        shown ? messages.choiceShown : messages.choiceHidden,
      );
      final result = _library.lastResult;
      // A saved change is described by where the choice now is.
      final message = result?.outcome == BoardEditOutcome.saved
          ? messages.editSavedAs(position)
          : boardEditMessage(messages, result);
      return CaregiverScaffold(
        title: labelsText(choice, board.languages),
        listKey: const Key('choice-detail-list'),
        status: message == null
            ? null
            : CaregiverStatus(
                key: const Key('choice-status'),
                message: message,
                isProblem: result?.outcome != BoardEditOutcome.saved,
              ),
        children: [
          Center(
            child: SizedBox.square(
              dimension: previewSize,
              // The preview is only a picture here; the words are below.
              child: ExcludeSemantics(
                child: IgnorePointer(
                  child: CommunicationChoiceCard(
                    key: const Key('choice-preview'),
                    choice: choice,
                    languages: board.languages.shown,
                    isSelected: false,
                    onActivate: () {},
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          CaregiverButton(
            key: const Key('choice-edit'),
            icon: Icons.edit_rounded,
            label: messages.choiceEdit,
            onPressed: ready ? () => _edit(context) : null,
          ),
          const SizedBox(height: 12),
          CaregiverButton(
            key: const Key('choice-move-earlier'),
            icon: Icons.arrow_upward_rounded,
            label: messages.choiceMoveEarlier,
            onPressed: ready && index > 0 ? () => _move(-1) : null,
          ),
          const SizedBox(height: 12),
          CaregiverButton(
            key: const Key('choice-move-later'),
            icon: Icons.arrow_downward_rounded,
            label: messages.choiceMoveLater,
            onPressed: ready && index < neighbors.length - 1
                ? () => _move(1)
                : null,
          ),
          const SizedBox(height: 12),
          CaregiverButton(
            key: const Key('choice-visibility'),
            icon: shown
                ? Icons.visibility_off_rounded
                : Icons.visibility_rounded,
            label: shown ? messages.choiceHide : messages.choiceShow,
            onPressed: ready
                ? () => _library.edit(
                    boardId,
                    (board) => board.withVisibility(choiceId, visible: !shown),
                  )
                : null,
          ),
          const SizedBox(height: 12),
          CaregiverButton(
            key: const Key('choice-back-to-board'),
            icon: Icons.arrow_back_rounded,
            label: messages.backToBoard,
            filled: true,
            onPressed: () => goBackToBoard(context),
          ),
          const SizedBox(height: 24),
          Text(
            messages.choiceSays(phrasesText(choice, board.languages)),
            style: body,
          ),
          const SizedBox(height: 8),
          Text(
            position,
            key: const Key('choice-place'),
            style: body.copyWith(fontWeight: FontWeight.w800),
          ),
        ],
      );
    },
  );
}
