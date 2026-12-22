import 'package:material_ui/material_ui.dart';

import '../../application/board_library_controller.dart';
import '../../application/care_bridge.dart';
import '../../domain/board/board.dart';
import '../../domain/board/board_problem.dart';
import '../care_bridge_theme.dart';
import '../messages.dart';
import '../widgets/board_edit_status.dart';
import '../widgets/caregiver_widgets.dart';
import '../widgets/choice_picture.dart';
import '../widgets/missing_page.dart';
import 'choice_text.dart';
import 'edit_news.dart';
import 'picture_row.dart';

/// Every place on the board a choice could go: the first page, the quick
/// answers, and each folder. The one it is in is marked, and those that
/// cannot take it say why.
class MoveChoiceScreen extends StatefulWidget {
  const MoveChoiceScreen({
    required this.app,
    required this.boardId,
    required this.choiceId,
    super.key,
  });
  final CareBridge app;
  final String boardId;
  final String choiceId;

  @override
  State<MoveChoiceScreen> createState() => _MoveChoiceScreenState();
}

class _MoveChoiceScreenState extends State<MoveChoiceScreen> with ClosingEdit {
  String get _boardId => widget.boardId;
  String get _id => widget.choiceId;

  @override
  BoardLibraryController get library => widget.app.library;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: library,
    builder: (context, _) {
      final messages = context.messages;
      final board = shown.byId(_boardId);
      final choice = board?.byId(_id);
      if (board == null || choice == null) {
        return MissingPage(
          library: library,
          name: 'place',
          title: messages.choiceMovePlace,
          message: messages.choiceMissing,
        );
      }
      final text = ChoiceText(messages, board);
      return CaregiverScaffold(
        title: messages.choiceMovePlace,
        listKey: const Key('place-list'),
        status: isClosing
            ? null
            : boardEditStatus(context, library, key: const Key('place-status')),
        children: [
          Text(
            messages.placeIntro(text.name(choice)),
            style: caregiverBodyStyle(context),
          ),
          const SizedBox(height: 16),
          for (final place in board.places) ...[
            _PlaceRow(
              key: Key(switch (place.folderId) {
                final id? => 'place-folder-$id',
                null when place == BoardPlace.home => 'place-home',
                null => 'place-quick-answers',
              }),
              board: board,
              place: place,
              isHere: board.placeOf(_id) == place,
              problem: shown.problemWith(
                _boardId,
                (board) => board.withMovedTo(_id, place),
              ),
              onMove: () => editAndClose(
                _boardId,
                (board) => board.withMovedTo(_id, place),
                messages.placeMoved(text.where(place)),
              ),
            ),
            const SizedBox(height: 12),
          ],
        ],
      );
    },
  );
}

class _PlaceRow extends StatelessWidget {
  const _PlaceRow({
    required this.board,
    required this.place,
    required this.isHere,
    required this.problem,
    required this.onMove,
    super.key,
  });
  final Board board;
  final BoardPlace place;

  /// Whether the choice is in this place now.
  final bool isHere;

  /// Why the choice cannot go here. Null when it can.
  final BoardProblem? problem;
  final VoidCallback onMove;

  @override
  Widget build(BuildContext context) {
    final messages = context.messages;
    final text = ChoiceText(messages, board);
    final name = text.title(place);
    final folder = switch (place.folderId) {
      null => null,
      final id => board.byId(id),
    };
    final where = folder == null ? null : text.where(board.placeOf(folder.id)!);
    final hidden = text.hiddenAround(place);
    final why = switch (problem) {
      final problem? when !isHere => text.problem(problem),
      _ => null,
    };
    final canMove = !isHere && why == null;
    return PictureRow(
      picture: folder == null
          ? _PlaceIcon(
              place == BoardPlace.home
                  ? Icons.home_rounded
                  : Icons.push_pin_rounded,
            )
          : ChoiceSwatch(choice: folder, size: PictureRow.pictureSize),
      title: name,
      trailing: canMove ? Icons.arrow_forward_rounded : null,
      semanticLabel: [
        name,
        ?where,
        ?hidden,
        if (isHere) messages.placeHere,
        ?why,
      ].map(asSentence).join(' '),
      semanticHint: messages.placeHint,
      onPressed: canMove ? onMove : null,
      details: [
        if (where != null) Text(where, style: caregiverBodyStyle(context)),
        if (hidden != null)
          PictureRowNote(icon: Icons.visibility_off_rounded, text: hidden),
        if (isHere)
          PictureRowNote(
            icon: Icons.check_circle_rounded,
            text: messages.placeHere,
          ),
        if (why != null) PictureRowNote(icon: Icons.block_rounded, text: why),
      ],
    );
  }
}

/// The picture of a place that has none of its own, sized and shaped like
/// that of a folder.
class _PlaceIcon extends StatelessWidget {
  const _PlaceIcon(this.icon);
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final palette = CareBridgePalette.of(context);
    return Container(
      width: PictureRow.pictureSize,
      height: PictureRow.pictureSize,
      decoration: BoxDecoration(
        color: palette.idleVisual,
        borderRadius: BorderRadius.circular(PictureRow.pictureSize * 0.22),
      ),
      child: Icon(icon, color: palette.ink, size: 48),
    );
  }
}
