import 'package:material_ui/material_ui.dart';

import '../../application/board_library_controller.dart';
import '../../application/care_bridge.dart';
import '../../domain/board/board.dart';
import '../../domain/board/board_text.dart';
import '../../domain/vocabulary/ready_made_boards.dart';
import '../../services/board_library_store.dart';
import '../messages.dart';
import '../widgets/board_edit_status.dart';
import '../widgets/caregiver_widgets.dart';
import 'choice_detail_screen.dart';
import 'choice_form_screen.dart';
import 'choice_row.dart';
import 'choice_text.dart';
import 'edit_news.dart';
import 'favorites_screen.dart';
import 'missing_page.dart';
import 'ready_made_choices_screen.dart';

/// Every choice in one place of a board, shown or hidden, in board order: on
/// the first page, in the quick answers, or inside a folder. Each opens its
/// own page; nothing here moves or changes on a single tap.
class ChoicesEditorScreen extends StatefulWidget {
  const ChoicesEditorScreen({
    required this.app,
    required this.boardId,
    this.place = BoardPlace.home,
    super.key,
  });
  final CareBridge app;
  final String boardId;
  final BoardPlace place;

  @override
  State<ChoicesEditorScreen> createState() => _ChoicesEditorScreenState();
}

class _ChoicesEditorScreenState extends State<ChoicesEditorScreen>
    with EditNews {
  CareBridge get _app => widget.app;
  String get _boardId => widget.boardId;
  BoardPlace get _place => widget.place;

  @override
  BoardLibraryController get library => _app.library;

  Future<void> _restore(Board board) async {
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
    await library.edit(
      _boardId,
      (board) => board.copyWith(
        choices: ReadyMadeBoards.originalChoices(board.vietnameseSelf),
        quickAnswers: const [],
        favoriteIds: const [],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: library,
    builder: (context, _) {
      final messages = context.messages;
      final board = library.library.byId(_boardId);
      final choices = board?.choicesIn(_place);
      if (board == null || choices == null) {
        return MissingPage(
          library: library,
          name: 'choices',
          title: messages.choicesTitle,
          message: board == null
              ? messages.choicesBoardMissing
              : messages.folderMissing,
        );
      }
      // Buttons stay enabled while a change saves, so keyboard and switch
      // focus is never lost; a request made meanwhile is ignored.
      final ready = library.isLoaded;
      final isInUse = _boardId == library.library.activeId;
      final isHome = _place == BoardPlace.home;
      return CaregiverScaffold(
        title: isHome
            ? messages.choicesTitle
            : ChoiceText(messages, board).title(_place),
        listKey: const Key('choices-editor-list'),
        status: boardEditStatus(
          context,
          library,
          key: const Key('choices-status'),
          saved:
              news ??
              (isInUse ? null : messages.editSavedAs(messages.choicesNotInUse)),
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
          _Introduction(library: library, board: board, place: _place),
          const SizedBox(height: 16),
          if (choices.isEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                messages.choicesEmpty,
                key: const Key('choices-empty'),
                style: caregiverBodyStyle(context)
                    .copyWith(fontWeight: FontWeight.w700),
              ),
            ),
          for (final (index, choice) in choices.indexed) ...[
            ChoiceRow(
              key: Key('choices-row-${choice.id}'),
              board: board,
              choice: choice,
              position: index + 1,
              count: choices.length,
              onOpen: ready
                  ? () => open(
                      (context) => ChoiceDetailScreen(
                        app: _app,
                        boardId: _boardId,
                        choiceId: choice.id,
                      ),
                    )
                  : null,
            ),
            const SizedBox(height: 12),
          ],
          const SizedBox(height: 12),
          _AddButtons(
            board: board,
            place: _place,
            onAdd: ready
                ? () => open(
                    (context) => ChoiceFormScreen(
                      app: _app,
                      boardId: _boardId,
                      place: _place,
                    ),
                  )
                : null,
            onAddReady: ready
                ? () => open(
                    (context) => ReadyMadeChoicesScreen(
                      app: _app,
                      boardId: _boardId,
                      place: _place,
                    ),
                  )
                : null,
          ),
          if (isHome) ...[
            const SizedBox(height: 32),
            _OtherPlaces(
              board: board,
              onOpenQuickAnswers: ready
                  ? () => open(
                      (context) => ChoicesEditorScreen(
                        app: _app,
                        boardId: _boardId,
                        place: BoardPlace.quickAnswers,
                      ),
                    )
                  : null,
              onOpenFavorites: ready
                  ? () => open(
                      (context) =>
                          FavoritesScreen(app: _app, boardId: _boardId),
                    )
                  : null,
            ),
            const SizedBox(height: 32),
            CaregiverButton(
              key: const Key('choices-restore-original'),
              icon: Icons.settings_backup_restore_rounded,
              label: messages.choicesRestoreOriginal,
              onPressed: ready ? () => _restore(board) : null,
            ),
          ],
        ],
      );
    },
  );
}

/// Which board and place the page is about, and what to know about them.
class _Introduction extends StatelessWidget {
  const _Introduction({
    required this.library,
    required this.board,
    required this.place,
  });
  final BoardLibraryController library;
  final Board board;
  final BoardPlace place;

  @override
  Widget build(BuildContext context) {
    final messages = context.messages;
    final text = ChoiceText(messages, board);
    final body = caregiverBodyStyle(context);
    final important = body.copyWith(fontWeight: FontWeight.w700);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        if (library.library.boards.length > 1)
          Text(
            [
              messages.choicesBoard(board.name),
              if (board.id != library.library.activeId)
                messages.choicesNotInUse,
            ].join('\n'),
            key: const Key('choices-board'),
            style: important,
          ),
        Text(switch (place.folderId) {
          final id? => messages.choicesInFolder(text.name(board.byId(id)!)),
          null when place == BoardPlace.home => messages.choicesIntro,
          null => messages.choicesQuickHelp(BoardLimits.maxQuickAnswers),
        }, style: body),
        if (text.hiddenAround(place) case final hidden?)
          Text(
            asSentence(hidden),
            key: const Key('choices-folder-hidden'),
            style: important,
          ),
        if (library.condition != LibraryCondition.fine)
          Text(
            messages.choicesLoadProblem,
            key: const Key('choices-load-problem'),
            style: important,
          ),
      ],
    );
  }
}

/// The two ways to add a choice, or why there is no room for one.
class _AddButtons extends StatelessWidget {
  const _AddButtons({
    required this.board,
    required this.place,
    required this.onAdd,
    required this.onAddReady,
  });
  final Board board;
  final BoardPlace place;
  final VoidCallback? onAdd;
  final VoidCallback? onAddReady;

  @override
  Widget build(BuildContext context) {
    final messages = context.messages;
    final isFull = board.roomIn(place) == 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        CaregiverButton(
          key: const Key('choices-add'),
          icon: Icons.add_rounded,
          label: messages.choicesAdd,
          onPressed: isFull ? null : onAdd,
        ),
        CaregiverButton(
          key: const Key('choices-add-ready'),
          icon: Icons.playlist_add_check_rounded,
          label: messages.choicesAddReady,
          onPressed: isFull ? null : onAddReady,
        ),
        if (isFull)
          Text(
            board.everyChoice.length >= BoardLimits.maxChoicesOnBoard
                ? messages.choicesBoardFull(BoardLimits.maxChoicesOnBoard)
                : place == BoardPlace.quickAnswers
                ? messages.choicesQuickFull(BoardLimits.maxQuickAnswers)
                : messages.choicesFull(BoardLimits.maxChoicesInPlace),
            key: const Key('choices-full'),
            style: caregiverBodyStyle(context),
          ),
      ],
    );
  }
}

/// What else a board has besides its first page and the folders on it.
class _OtherPlaces extends StatelessWidget {
  const _OtherPlaces({
    required this.board,
    required this.onOpenQuickAnswers,
    required this.onOpenFavorites,
  });
  final Board board;
  final VoidCallback? onOpenQuickAnswers;
  final VoidCallback? onOpenFavorites;

  @override
  Widget build(BuildContext context) {
    final messages = context.messages;
    final text = ChoiceText(messages, board);
    final body = caregiverBodyStyle(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CaregiverLink(
          key: const Key('choices-quick-answers'),
          icon: Icons.push_pin_rounded,
          title: messages.placeQuickAnswers,
          value: board.quickAnswers.isEmpty
              ? messages.choicesCount(0)
              : board.quickAnswers.map(text.name).join(', '),
          onPressed: onOpenQuickAnswers,
        ),
        const SizedBox(height: 8),
        Text(
          messages.choicesQuickHelp(BoardLimits.maxQuickAnswers),
          style: body,
        ),
        const SizedBox(height: 24),
        CaregiverLink(
          key: const Key('choices-favorites'),
          icon: Icons.star_rounded,
          title: messages.favoritesTitle,
          value: messages.choicesCount(board.favoriteIds.length),
          onPressed: onOpenFavorites,
        ),
        if (!board.options.showsFavorites) ...[
          const SizedBox(height: 8),
          Text(messages.favoritePageOff, style: body),
        ],
      ],
    );
  }
}
