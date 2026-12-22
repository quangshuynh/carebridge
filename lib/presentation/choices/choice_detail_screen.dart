import 'package:material_ui/material_ui.dart';

import '../../application/board_library_controller.dart';
import '../../application/care_bridge.dart';
import '../../domain/board/board.dart';
import '../../domain/board/board_choice.dart';
import '../../domain/board/board_text.dart';
import '../messages.dart';
import '../widgets/board_edit_status.dart';
import '../widgets/caregiver_widgets.dart';
import '../widgets/communication_choice_card.dart';
import '../widgets/missing_page.dart';
import 'choice_form_screen.dart';
import 'choice_text.dart';
import 'choices_editor_screen.dart';
import 'edit_news.dart';
import 'move_choice_screen.dart';

/// One choice: a preview, then buttons that stay in the same place however
/// often they are used, so moving a choice never moves the button under the
/// caregiver's finger. What changed is described below the buttons.
class ChoiceDetailScreen extends StatefulWidget {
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

  @override
  State<ChoiceDetailScreen> createState() => _ChoiceDetailScreenState();
}

class _ChoiceDetailScreenState extends State<ChoiceDetailScreen>
    with EditNews, ClosingEdit {
  /// Whether the choice already was a folder when the page was opened. The
  /// link to the choices inside then keeps its place near the top. Otherwise
  /// it appears below the switch that makes a folder, where it cannot push
  /// that switch away from the finger.
  late final bool _startedAsFolder;

  CareBridge get _app => widget.app;
  String get _boardId => widget.boardId;
  String get _id => widget.choiceId;

  @override
  BoardLibraryController get library => _app.library;

  @override
  void initState() {
    super.initState();
    _startedAsFolder =
        library.library.byId(_boardId)?.byId(_id)?.opensFolder ?? false;
  }

  void _change(Board Function(Board board) change) =>
      library.edit(_boardId, change);

  Future<void> _delete(Board board, BoardChoice choice) async {
    final messages = context.messages;
    final name = ChoiceText(messages, board).name(choice);
    final inside = choice.everyChoiceInside.length;
    final confirmed = await confirmCaregiverAction(
      context,
      dialogKey: const Key('choice-delete-confirmation'),
      title: messages.choiceDeleteTitle(name),
      message: [
        if (inside > 0) messages.choiceDeleteInside(inside),
        messages.choiceDeleteBody,
      ].join(' '),
      cancelLabel: messages.choiceDeleteCancel,
      confirmLabel: messages.choiceDelete,
      cancelKey: const Key('choice-delete-cancel'),
      confirmKey: const Key('choice-delete-confirm'),
    );
    if (!confirmed || !mounted) return;
    await editAndClose(
      _boardId,
      (board) => board.withRemoved(_id),
      messages.choiceDeleted(name),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: library,
    builder: (context, _) {
      final messages = context.messages;
      final board = shown.byId(_boardId);
      final place = board?.placeOf(_id);
      if (board == null || place == null) {
        return MissingPage(
          library: library,
          name: 'choice',
          title: messages.choiceTitle,
          message: messages.choiceMissing,
        );
      }
      // Buttons stay enabled while a change saves, so keyboard and switch
      // focus is never lost; a request made meanwhile is ignored.
      final ready = library.isLoaded;
      final text = ChoiceText(messages, board);
      final body = caregiverBodyStyle(context);
      final choice = board.byId(_id)!;
      final neighbors = board.choicesIn(place)!;
      final index = neighbors.indexOf(choice);
      final isVisible = choice.isVisible;
      final position = index + 1;
      final count = neighbors.length;
      final visibility = text.visibility(choice);
      final whyKept = shown.problemWith(
        _boardId,
        (board) => board.withRemoved(_id),
      );
      return CaregiverScaffold(
        title: text.labels(choice),
        listKey: const Key('choice-detail-list'),
        status: isClosing
            ? null
            : boardEditStatus(
                context,
                library,
                key: const Key('choice-status'),
                // A saved change is described by where the choice now is.
                saved:
                    news ??
                    messages.editSavedAs(
                      messages.choicePlace(position, count, visibility),
                    ),
              ),
        children: [
          Center(
            child: SizedBox.square(
              dimension: ChoiceDetailScreen.previewSize,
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
            onPressed: ready
                ? () => open(
                    (context) => ChoiceFormScreen(
                      app: _app,
                      boardId: _boardId,
                      place: place,
                      editing: choice,
                    ),
                  )
                : null,
          ),
          const SizedBox(height: 12),
          if (_startedAsFolder) ...[
            _insideLink(choice),
            const SizedBox(height: 12),
          ],
          CaregiverButton(
            key: const Key('choice-move-earlier'),
            icon: Icons.arrow_upward_rounded,
            label: messages.choiceMoveEarlier,
            onPressed: ready && index > 0
                ? () => _change((board) => board.withMoved(_id, -1))
                : null,
          ),
          const SizedBox(height: 12),
          CaregiverButton(
            key: const Key('choice-move-later'),
            icon: Icons.arrow_downward_rounded,
            label: messages.choiceMoveLater,
            onPressed: ready && index < neighbors.length - 1
                ? () => _change((board) => board.withMoved(_id, 1))
                : null,
          ),
          const SizedBox(height: 12),
          CaregiverButton(
            key: const Key('choice-visibility'),
            icon: isVisible
                ? Icons.visibility_off_rounded
                : Icons.visibility_rounded,
            label: isVisible ? messages.choiceHide : messages.choiceShow,
            onPressed: ready
                ? () => _change(
                    (board) => board.withVisibility(_id, visible: !isVisible),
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
          // As much room for either, so the switches below never move.
          IndexedStack(
            index: choice.isSpoken ? 0 : 1,
            children: [
              Text(messages.choiceSays(text.phrases(choice)), style: body),
              Text(messages.folderSilent, style: body),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            place == BoardPlace.home
                ? messages.choicePlace(position, count, visibility)
                : messages.choicePlaceIn(
                    text.where(place),
                    position,
                    count,
                    visibility,
                  ),
            key: const Key('choice-place'),
            style: body.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 32),
          CaregiverLink(
            key: const Key('choice-move-place'),
            icon: Icons.drive_file_move_rounded,
            title: messages.choiceMovePlace,
            value: text.where(place),
            onPressed: ready
                ? () => open(
                    (context) => MoveChoiceScreen(
                      app: _app,
                      boardId: _boardId,
                      choiceId: _id,
                    ),
                  )
                : null,
          ),
          const SizedBox(height: 32),
          ..._switches(board, choice),
          const SizedBox(height: 32),
          CaregiverButton(
            key: const Key('choice-delete'),
            icon: Icons.delete_outline_rounded,
            label: messages.choiceDelete,
            onPressed: ready && whyKept == null
                ? () => _delete(board, choice)
                : null,
          ),
          if (whyKept != null) ...[
            const SizedBox(height: 8),
            Text(
              text.problem(whyKept),
              key: const Key('choice-delete-reason'),
              style: body,
            ),
          ],
        ],
      );
    },
  );

  Widget _insideLink(BoardChoice choice) => CaregiverLink(
    key: const Key('choice-inside'),
    icon: Icons.folder_open_rounded,
    title: context.messages.choiceInside,
    value: context.messages.choicesCount(choice.folder?.choices.length ?? 0),
    onPressed: library.isLoaded && choice.opensFolder
        ? () => open(
            (context) => ChoicesEditorScreen(
              app: _app,
              boardId: _boardId,
              place: BoardPlace.folder(_id),
            ),
          )
        : null,
  );

  List<Widget> _switches(Board board, BoardChoice choice) {
    final messages = context.messages;
    final text = ChoiceText(messages, board);
    final ready = library.isLoaded;
    final isFavorite = board.favoriteIds.contains(_id);
    final isFull =
        !isFavorite &&
        board.favoriteIds.length >= BoardLimits.maxChoicesInPlace;
    final folder = choice.folder;
    final whyFixed = shown.problemWith(
      _boardId,
      (board) => board.withFolder(_id, opens: folder == null),
    );
    return [
      CaregiverSwitch(
        name: 'choice-favorite',
        icon: Icons.star_rounded,
        title: messages.choiceFavorite,
        help: [
          messages.favoriteHelp,
          if (isFull) messages.favoriteFull(BoardLimits.maxChoicesInPlace),
        ].join(' '),
        value: isFavorite,
        onChanged: ready && folder == null && !isFull
            ? (value) =>
                  _change((board) => board.withFavorite(_id, favorite: value))
            : null,
      ),
      if (!board.options.showsFavorites) ...[
        const SizedBox(height: 8),
        Text(messages.favoritePageOff, style: caregiverBodyStyle(context)),
        const SizedBox(height: 8),
      ],
      const SizedBox(height: 12),
      CaregiverSwitch(
        name: 'choice-folder',
        icon: Icons.folder_rounded,
        title: messages.folderOpens,
        help: [
          messages.folderHelp,
          if (whyFixed != null) text.problem(whyFixed),
        ].join(' '),
        value: folder != null,
        onChanged: ready && whyFixed == null
            ? (value) => _change((board) => board.withFolder(_id, opens: value))
            : null,
      ),
      if (folder != null) ...[
        const SizedBox(height: 12),
        if (!_startedAsFolder) ...[
          _insideLink(choice),
          const SizedBox(height: 12),
        ],
        CaregiverSwitch(
          name: 'choice-folder-speaks',
          icon: Icons.volume_up_rounded,
          title: messages.folderSpeaks,
          help: messages.folderSpeaksHelp(text.phrases(choice)),
          value: folder.saysPhrase,
          onChanged: ready
              ? (value) => _change(
                  (board) => board.withFolderSpeech(_id, saysPhrase: value),
                )
              : null,
        ),
      ],
    ];
  }
}
