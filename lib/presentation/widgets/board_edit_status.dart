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

/// The words for the latest change to the boards. Null when there is nothing
/// to say. [saved] takes the place of the usual words for a saved change.
String? _news(
  AppLocalizations messages,
  BoardEditResult? result,
  String? saved,
) => result != null && result.isSaved && result.kind == BoardEditKind.change
    ? saved ?? messages.editSaved
    : boardEditMessage(messages, result);

/// A [BoardEditBar] for a page on which changes are rare: null, for no bar,
/// while there is nothing to say.
Widget? boardEditStatus(
  BuildContext context,
  BoardLibraryController library, {
  required Key key,
}) => _news(context.messages, library.lastResult, null) == null
    ? null
    // It may come up just where a finger is changing something.
    : TouchGuard(
        child: BoardEditBar(library: library, messageKey: key),
      );

/// The bar at the bottom of a page that changes boards, for
/// [CaregiverScaffold.status]: what the latest change did, and buttons to
/// take it back or make it again.
///
/// It is there from the start and keeps its height. So it never comes up
/// over the button that was just pressed, and what was changed on another
/// page can be undone here too.
class BoardEditBar extends StatelessWidget {
  const BoardEditBar({
    required this.library,
    required this.messageKey,
    this.saved,
    this.otherwise,
    this.isClosing = false,
    super.key,
  });
  final BoardLibraryController library;

  /// Given to the message about a change.
  final Key messageKey;

  /// Says more about a saved change than that it was saved.
  final String? saved;

  /// Takes the place of the usual words while there is no message about a
  /// change to the boards.
  final Widget? otherwise;

  /// Whether the page is on its way out, and the next one says what changed.
  final bool isClosing;

  @override
  Widget build(BuildContext context) {
    final messages = context.messages;
    final result = library.lastResult;
    final news = isClosing ? null : _news(messages, result, saved);
    final message = switch (otherwise) {
      final otherwise? when news == null => otherwise,
      _ => CaregiverStatus(
        key: news == null ? const Key('edit-idle') : messageKey,
        message: news ?? messages.editIdle,
        isProblem: news != null && !result!.isSaved,
        isNews: news != null,
        inTurnWith: [
          messages.editIdle,
          saved ?? messages.editSaved,
          messages.editUndone,
          messages.editRedone,
        ],
      ),
    };
    CaregiverSmallButton undo({required bool staysOnOneLine}) =>
        CaregiverSmallButton(
          key: const Key('edit-undo'),
          icon: Icons.undo_rounded,
          label: messages.editUndo,
          staysOnOneLine: staysOnOneLine,
          onPressed: library.canUndo ? library.undo : null,
        );
    CaregiverSmallButton redo({required bool staysOnOneLine}) =>
        CaregiverSmallButton(
          key: const Key('edit-redo'),
          icon: Icons.redo_rounded,
          label: messages.editRedo,
          staysOnOneLine: staysOnOneLine,
          onPressed: library.canRedo ? library.redo : null,
        );
    return LayoutBuilder(
      builder: (context, constraints) =>
          constraints.maxWidth >= MediaQuery.textScalerOf(context).scale(480)
          ? Row(
              spacing: 12,
              children: [
                Expanded(child: message),
                undo(staysOnOneLine: false),
                redo(staysOnOneLine: false),
              ],
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                Flexible(child: message),
                Row(
                  spacing: 12,
                  children: [
                    Expanded(child: undo(staysOnOneLine: true)),
                    Expanded(child: redo(staysOnOneLine: true)),
                  ],
                ),
              ],
            ),
    );
  }
}
