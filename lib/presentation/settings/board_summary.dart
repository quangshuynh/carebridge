import 'package:material_ui/material_ui.dart';

import '../../application/board_library_controller.dart';
import '../../domain/board/board.dart';
import '../../domain/board/board_library.dart';
import '../../l10n/app_localizations.dart';
import '../care_bridge_theme.dart';
import '../caregiver_route.dart';
import '../messages.dart';
import '../widgets/caregiver_widgets.dart';
import '../widgets/choice_picture.dart';
import '../widgets/fitted_text.dart';
import '../widgets/focus_ring.dart';

/// The first few pictures on a board's main page, to know it by.
class BoardPictures extends StatelessWidget {
  const BoardPictures(this.board, {super.key});
  final Board board;

  static const _count = 4;
  static const _size = 48.0;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 6,
    runSpacing: 6,
    children: [
      for (final choice in board.slotsIn(BoardPlace.home).nonNulls.take(_count))
        ChoiceSwatch(choice: choice, size: _size),
    ],
  );
}

/// A board's pictures, name, and number of choices, and whether it is the
/// one in use.
class BoardSummary extends StatelessWidget {
  const BoardSummary({required this.board, required this.isInUse, super.key});
  final Board board;
  final bool isInUse;

  /// The same in words, for a screen reader.
  static String text(
    AppLocalizations messages,
    Board board, {
    required bool isInUse,
  }) => [
    messages.nameOf(board),
    messages.boardChoiceCount(board.everyChoice.length),
    if (isInUse) messages.boardInUse,
  ].join('. ');

  @override
  Widget build(BuildContext context) {
    final messages = context.messages;
    final body = caregiverBodyStyle(context);
    return Semantics(
      container: true,
      label: text(messages, board, isInUse: isInUse),
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (board.isUsable) ...[
              BoardPictures(board),
              const SizedBox(height: 8),
            ],
            FittedText(
              messages.nameOf(board),
              style: caregiverTitleStyle(context),
              maxLines: 4,
              minFontSize: 18,
              textAlign: TextAlign.start,
            ),
            Text(
              messages.boardChoiceCount(board.everyChoice.length),
              style: body,
            ),
            if (isInUse)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Row(
                  children: [
                    Icon(
                      Icons.check_circle_rounded,
                      color: CareBridgePalette.of(context).ink,
                      size: 24,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        messages.boardInUse,
                        style: body.copyWith(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// A large button that opens a page about what [child] shows.
class OpenRow extends StatelessWidget {
  const OpenRow({
    required this.label,
    required this.onOpen,
    required this.child,
    super.key,
  });

  /// What [child] shows in words, for a screen reader.
  final String label;
  final VoidCallback onOpen;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final palette = CareBridgePalette.of(context);
    return Semantics(
      button: true,
      label: label,
      onTap: onOpen,
      excludeSemantics: true,
      child: FocusRing(
        child: Material(
          color: palette.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: caregiverBorder(palette),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onOpen,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(child: child),
                  const SizedBox(width: 8),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: palette.ink,
                    size: 32,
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

/// Opens a page about boards. Resolves to what it did, for the status below
/// to say, when it closed itself after a change.
Future<String?> openBoardPage(
  BuildContext context,
  BoardLibraryController library,
  WidgetBuilder page,
) async {
  library.clearResult();
  final done = await Navigator.of(context)
      .push(caregiverRoute<String>(context, page));
  // Any other change was already told on that page.
  if (done == null) library.clearResult();
  return done;
}

/// Every board of [library] with how many choices it has, in one line.
String boardsText(AppLocalizations messages, BoardLibrary library) => [
  for (final board in library.boards)
    messages.importBoard(messages.nameOf(board), board.everyChoice.length),
].join(', ');
