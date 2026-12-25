import 'package:material_ui/material_ui.dart';

import '../../application/board_library_controller.dart';
import '../../application/care_bridge.dart';
import '../../domain/board/board.dart';
import '../../domain/board/board_library.dart';
import '../../domain/board/board_text.dart';
import '../board/board_preview.dart';
import '../care_bridge_theme.dart';
import '../caregiver_route.dart';
import '../choices/choices_editor_screen.dart';
import '../messages.dart';
import '../widgets/board_edit_status.dart';
import '../widgets/caregiver_widgets.dart';
import '../widgets/fitted_text.dart';
import '../widgets/missing_page.dart';
import 'board_form_screen.dart';
import 'board_layout_screen.dart';
import 'board_summary.dart';
import 'languages_screen.dart';

/// One board: use it, change it, copy it, or delete it.
class BoardScreen extends StatefulWidget {
  const BoardScreen({required this.app, required this.boardId, super.key});
  final CareBridge app;
  final String boardId;

  @override
  State<BoardScreen> createState() => _BoardScreenState();
}

class _BoardScreenState extends State<BoardScreen> {
  /// What the latest change did, in words that say more than "saved".
  String? _done;

  BoardLibraryController get _library => widget.app.library;

  Future<void> _open(WidgetBuilder page) async {
    final done = await openBoardPage(context, _library, page);
    if (mounted) setState(() => _done = done);
  }

  Future<void> _use(Board board) async {
    final messages = context.messages;
    final done = messages.boardNowInUse(messages.nameOf(board));
    final result = await _library.change(
      (library) => library.withActive(board.id),
    );
    if (mounted && result.isSaved) setState(() => _done = done);
  }

  /// Changes the boards and goes back to the list, which says [done].
  Future<void> _changeAndClose(
    String done,
    BoardLibrary Function(BoardLibrary library) change,
  ) async {
    final result = await _library.change(change);
    if (mounted && result.isSaved) closePage(context, done);
  }

  Future<void> _copy(Board board) {
    final messages = context.messages;
    final name = _library.library.availableName(
      messages.nameOf(board),
      write: messages.boardCopyName,
    );
    return _changeAndClose(
      messages.boardAdded(name),
      (library) => library.withCopy(board.id, name: name),
    );
  }

  Future<void> _delete(Board board) async {
    final messages = context.messages;
    final confirmed = await confirmCaregiverAction(
      context,
      dialogKey: const Key('board-delete-confirmation'),
      title: messages.boardDeleteTitle,
      message: messages.boardDeleteBody(
        messages.nameOf(board),
        board.everyChoice.length,
      ),
      cancelLabel: messages.boardDeleteCancel,
      confirmLabel: messages.boardDeleteConfirm,
      cancelKey: const Key('board-delete-cancel'),
      confirmKey: const Key('board-delete-confirm'),
    );
    if (!confirmed) return;
    await _changeAndClose(
      messages.boardDeleted(messages.nameOf(board)),
      (library) => library.withRemoved(board.id),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _library,
    builder: (context, _) {
      final messages = context.messages;
      final library = _library.library;
      final board = library.byId(widget.boardId);
      final isInUse = widget.boardId == library.activeId;
      // Undoing may take the board itself away.
      if (board == null) {
        return MissingPage(
          library: _library,
          name: 'board',
          title: messages.boardTitle,
          message: messages.boardGone,
        );
      }
      return CaregiverScaffold(
        title: messages.boardTitle,
        listKey: const Key('board-list'),
        status: BoardEditBar(
          library: _library,
          messageKey: const Key('board-status'),
          saved: _done ?? (isInUse ? null : messages.boardSavedNotInUse),
        ),
        children: _children(board, isInUse: isInUse, isFull: library.isFull),
      );
    },
  );

  List<Widget> _children(
    Board board, {
    required bool isInUse,
    required bool isFull,
  }) {
    final messages = context.messages;
    final body = caregiverBodyStyle(context);
    return [
      BoardSummary(board: board, isInUse: false),
      const SizedBox(height: 16),
      _UseButton(
        isInUse: isInUse,
        onUse: board.isUsable ? () => _use(board) : null,
      ),
      if (!board.isUsable) ...[
        const SizedBox(height: 8),
        Text(
          messages.boardNotUsable,
          key: const Key('board-not-usable'),
          style: body,
        ),
      ],
      const SizedBox(height: 12),
      CaregiverButton(
        key: const Key('board-back-to-board'),
        icon: Icons.arrow_back_rounded,
        label: messages.backToBoard,
        onPressed: () => goBackToBoard(context),
      ),
      const SizedBox(height: 32),
      CaregiverLink(
        key: const Key('board-choices'),
        icon: Icons.grid_view_rounded,
        title: messages.editChoices,
        onPressed: () => _open(
          (context) => ChoicesEditorScreen(app: widget.app, boardId: board.id),
        ),
      ),
      const SizedBox(height: 12),
      TryBoardButton(app: widget.app, boardId: board.id),
      const SizedBox(height: 12),
      CaregiverLink(
        key: const Key('board-layout'),
        icon: Icons.dashboard_customize_rounded,
        title: messages.layoutTitle,
        value: layoutSummary(messages, board.options),
        onPressed: () => _open(
          (context) => BoardLayoutScreen(app: widget.app, boardId: board.id),
        ),
      ),
      const SizedBox(height: 12),
      CaregiverLink(
        key: const Key('board-languages'),
        icon: Icons.translate_rounded,
        title: messages.languageTitle,
        value: languagesSummary(board),
        onPressed: () => _open(
          (context) => LanguagesScreen(app: widget.app, boardId: board.id),
        ),
      ),
      const SizedBox(height: 12),
      CaregiverLink(
        key: const Key('board-rename'),
        icon: Icons.edit_rounded,
        title: messages.boardRename,
        onPressed: () => _open(
          (context) => BoardFormScreen(app: widget.app, renaming: board),
        ),
      ),
      const SizedBox(height: 32),
      CaregiverButton(
        key: const Key('board-copy'),
        icon: Icons.copy_rounded,
        label: messages.boardCopy,
        onPressed: isFull ? null : () => _copy(board),
      ),
      const SizedBox(height: 12),
      CaregiverButton(
        key: const Key('board-delete'),
        icon: Icons.delete_outline_rounded,
        label: messages.boardDelete,
        onPressed: isInUse ? null : () => _delete(board),
      ),
      // Last, so that they never move a button when they appear.
      for (final (key, reason) in [
        if (isFull) ('board-limit', messages.boardLimit(BoardLimits.maxBoards)),
        if (isInUse) ('board-delete-in-use', messages.boardDeleteInUse),
      ]) ...[
        const SizedBox(height: 8),
        Text(reason, key: Key(key), style: body),
      ],
    ];
  }
}

/// Puts a board in use or, for the one that is, says so in the same space,
/// so nothing below moves when it is pressed.
class _UseButton extends StatelessWidget {
  const _UseButton({required this.isInUse, required this.onUse});
  final bool isInUse;
  final VoidCallback? onUse;

  @override
  Widget build(BuildContext context) {
    final messages = context.messages;
    final palette = CareBridgePalette.of(context);
    return Stack(
      children: [
        Visibility(
          visible: !isInUse,
          maintainState: true,
          maintainAnimation: true,
          maintainSize: true,
          child: CaregiverButton(
            key: const Key('board-use'),
            icon: Icons.check_circle_outline_rounded,
            label: messages.boardUse,
            filled: true,
            onPressed: onUse,
          ),
        ),
        if (isInUse)
          Positioned.fill(
            child: DecoratedBox(
              key: const Key('board-in-use'),
              decoration: BoxDecoration(
                color: palette.idleVisual,
                borderRadius: BorderRadius.circular(20),
                border: Border.fromBorderSide(caregiverBorder(palette)),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.check_circle_rounded,
                      color: palette.ink,
                      size: 32,
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: FittedText(
                        messages.boardInUse,
                        style: caregiverTitleStyle(context),
                        maxLines: 1,
                        minFontSize: 18,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}
