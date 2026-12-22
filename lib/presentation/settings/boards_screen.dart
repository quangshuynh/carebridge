import 'package:material_ui/material_ui.dart';

import '../../application/board_library_controller.dart';
import '../../application/care_bridge.dart';
import '../../domain/board/board_text.dart';
import '../messages.dart';
import '../widgets/board_edit_status.dart';
import '../widgets/caregiver_widgets.dart';
import 'board_form_screen.dart';
import 'board_screen.dart';
import 'board_summary.dart';

/// Every board, with the one in use marked. Each opens its own page; nothing
/// here changes on a single tap.
class BoardsScreen extends StatefulWidget {
  const BoardsScreen({required this.app, super.key});
  final CareBridge app;

  @override
  State<BoardsScreen> createState() => _BoardsScreenState();
}

class _BoardsScreenState extends State<BoardsScreen> {
  /// What the page that was open did, when it closed itself after a change.
  String? _done;

  BoardLibraryController get _library => widget.app.library;

  Future<void> _open(WidgetBuilder page) async {
    final done = await openBoardPage(context, _library, page);
    if (mounted) setState(() => _done = done);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _library,
    builder: (context, _) {
      final messages = context.messages;
      final library = _library.library;
      return CaregiverScaffold(
        title: messages.boardListTitle,
        listKey: const Key('boards-list'),
        status: boardEditStatus(
          context,
          _library,
          key: const Key('boards-status'),
          saved: _done,
        ),
        children: [
          CaregiverButton(
            key: const Key('boards-back-to-board'),
            icon: Icons.arrow_back_rounded,
            label: messages.backToBoard,
            filled: true,
            onPressed: () => goBackToBoard(context),
          ),
          const SizedBox(height: 16),
          Text(messages.boardListIntro, style: caregiverBodyStyle(context)),
          const SizedBox(height: 16),
          for (final board in library.boards) ...[
            OpenRow(
              key: Key('boards-row-${board.id}'),
              label: BoardSummary.text(
                messages,
                board,
                isInUse: board.id == library.activeId,
              ),
              onOpen: () => _open(
                (context) => BoardScreen(app: widget.app, boardId: board.id),
              ),
              child: BoardSummary(
                board: board,
                isInUse: board.id == library.activeId,
              ),
            ),
            const SizedBox(height: 12),
          ],
          const SizedBox(height: 12),
          CaregiverButton(
            key: const Key('boards-add'),
            icon: Icons.add_rounded,
            label: messages.boardAdd,
            onPressed: library.isFull
                ? null
                : () => _open((context) => BoardFormScreen(app: widget.app)),
          ),
          if (library.isFull) ...[
            const SizedBox(height: 8),
            Text(
              messages.boardLimit(BoardLimits.maxBoards),
              key: const Key('boards-limit'),
              style: caregiverBodyStyle(context),
            ),
          ],
        ],
      );
    },
  );
}
