import 'package:material_ui/material_ui.dart';

import '../../application/board_library_controller.dart';
import '../../domain/board/board_problem.dart';
import '../../domain/board/board_text.dart';
import '../../l10n/app_localizations.dart';
import '../../services/board_library_store.dart';
import '../messages.dart';
import 'caregiver_widgets.dart';
import 'touch_guard.dart';

/// The outcome of a change to the boards in plain words. Null when there is
/// nothing to say.
String? boardEditMessage(AppLocalizations messages, BoardEditResult? result) =>
    switch (result?.outcome) {
      null || BoardEditOutcome.ignored => null,
      BoardEditOutcome.saved => switch (result!.kind) {
        BoardEditKind.change => messages.editSaved,
        BoardEditKind.undo => messages.editUndone,
        BoardEditKind.redo => messages.editRedone,
        BoardEditKind.restore => messages.editRestored,
        BoardEditKind.startOver => messages.editStartedOver,
        BoardEditKind.import => messages.backupImported,
      },
      BoardEditOutcome.saveFailed => messages.editSaveFailed,
      BoardEditOutcome.rejected => switch (result!.problem) {
        BoardProblem.noneVisible => messages.editNoneVisible,
        BoardProblem.tooMany => messages.editTooMany(
          BoardLimits.maxChoicesInPlace,
        ),
        BoardProblem.unknownChoice => messages.editUnknownChoice,
        _ => messages.editNotAllowed,
      },
    };

/// What became of saved boards that could not be read. Null when they could.
String? boardLoadProblem(
  AppLocalizations messages,
  LibraryCondition condition,
) => switch (condition) {
  LibraryCondition.fine => null,
  LibraryCondition.recovered => messages.choicesRecovered(
    messages.versionListTitle,
  ),
  LibraryCondition.unreadable => messages.choicesLoadProblem,
};

/// What the latest change to the boards did, with buttons to take it back or
/// make it again, for [CaregiverScaffold.status]. Null while there is nothing
/// to say. [saved] replaces the words for a saved change, to say more than
/// that it was saved. [key] is given to the message.
Widget? boardEditStatus(
  BuildContext context,
  BoardLibraryController library, {
  required Key key,
  String? saved,
}) {
  final messages = context.messages;
  final result = library.lastResult;
  if (result == null) return null;
  final message =
      saved != null && result.isSaved && result.kind == BoardEditKind.change
      ? saved
      : boardEditMessage(messages, result);
  if (message == null) return null;
  return Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Flexible(
        child: CaregiverStatus(
          key: key,
          message: message,
          isProblem: !result.isSaved,
        ),
      ),
      if (library.canUndo || library.canRedo) ...[
        const SizedBox(height: 12),
        // They may come up just where a finger is changing something. Both
        // stay, so that neither takes the place of the other under it.
        TouchGuard(
          child: Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              CaregiverSmallButton(
                key: const Key('edit-undo'),
                icon: Icons.undo_rounded,
                label: messages.editUndo,
                onPressed: library.canUndo ? library.undo : null,
              ),
              CaregiverSmallButton(
                key: const Key('edit-redo'),
                icon: Icons.redo_rounded,
                label: messages.editRedo,
                onPressed: library.canRedo ? library.redo : null,
              ),
            ],
          ),
        ),
      ],
    ],
  );
}
