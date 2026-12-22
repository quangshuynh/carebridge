import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../application/board_library_controller.dart';
import '../../application/care_bridge.dart';
import '../../domain/board/board.dart';
import '../messages.dart';
import '../widgets/board_edit_status.dart';
import '../widgets/caregiver_widgets.dart';
import '../widgets/missing_page.dart';
import 'choice_detail_screen.dart';
import 'choice_row.dart';
import 'choice_text.dart';
import 'edit_news.dart';

/// The favorites of a board, in the order the favorites page shows them.
/// Choices become favorites, or stop being one, on their own pages.
class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({required this.app, required this.boardId, super.key});
  final CareBridge app;
  final String boardId;

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> with EditNews {
  /// Everything on the page, and each favorite, to know how far one moves.
  final _content = GlobalKey();
  final _favorites = <String, GlobalKey>{};

  /// Empty room before and after the content, for when following a favorite
  /// takes the page further than it could scroll.
  double _roomBefore = 0;
  double _roomAfter = 0;

  String get _boardId => widget.boardId;

  @override
  BoardLibraryController get library => widget.app.library;

  Future<void> _move(Board board, String id, int offset) async {
    final messages = context.messages;
    final ids = board.favoriteIds;
    final position = ids.indexOf(id) + offset;
    final result = await library.edit(
      _boardId,
      (board) => board.withFavoriteMoved(id, offset),
    );
    if (!mounted || !result.isSaved) return;
    tell(
      messages.favoriteMoved(
        ChoiceText(messages, board).name(board.byId(id)!),
        position + 1,
        ids.length,
      ),
    );
    final passed = _favorites[ids[position]]!.currentContext!.size!.height;
    _follow(offset * passed);
  }

  /// Scrolls along with a favorite about to be shown [distance] further down
  /// the page, so that the button just pressed stays under the finger.
  void _follow(double distance) {
    final content = _content.currentContext!;
    final position = Scrollable.of(content).position;
    final height = content.size!.height - _roomBefore - _roomAfter;
    final offset = position.pixels - _roomBefore + distance;
    setState(() {
      _roomBefore = math.max(0, -offset);
      _roomAfter = math.max(0, offset + position.viewportDimension - height);
    });
    position.jumpTo(math.max(0, offset));
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: library,
    builder: (context, _) {
      final messages = context.messages;
      final board = library.library.byId(_boardId);
      if (board == null) {
        return MissingPage(
          library: library,
          name: 'favorites',
          title: messages.favoritesTitle,
          message: messages.boardGone,
        );
      }
      final ids = board.favoriteIds;
      final body = caregiverBodyStyle(context);
      return CaregiverScaffold(
        title: messages.favoritesTitle,
        listKey: const Key('favorites-list'),
        status: boardEditStatus(
          context,
          library,
          key: const Key('favorites-status'),
          saved: news,
        ),
        children: [
          Column(
            key: _content,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(height: _roomBefore),
              CaregiverButton(
                key: const Key('favorites-back-to-board'),
                icon: Icons.arrow_back_rounded,
                label: messages.backToBoard,
                filled: true,
                onPressed: () => goBackToBoard(context),
              ),
              const SizedBox(height: 16),
              Text(
                ids.isEmpty ? messages.favoritesEmpty : messages.favoritesIntro,
                style: body,
              ),
              if (!board.options.showsFavorites) ...[
                const SizedBox(height: 12),
                Text(
                  messages.favoritePageOff,
                  key: const Key('favorites-page-off'),
                  style: body.copyWith(fontWeight: FontWeight.w700),
                ),
              ],
              const SizedBox(height: 16),
              for (final (index, id) in ids.indexed)
                _Favorite(
                  key: _favorites.putIfAbsent(id, GlobalKey.new),
                  board: board,
                  id: id,
                  onOpen: () => open(
                    (context) => ChoiceDetailScreen(
                      app: widget.app,
                      boardId: _boardId,
                      choiceId: id,
                    ),
                  ),
                  onEarlier: index > 0 ? () => _move(board, id, -1) : null,
                  onLater: index < ids.length - 1
                      ? () => _move(board, id, 1)
                      : null,
                ),
              SizedBox(height: _roomAfter),
            ],
          ),
        ],
      );
    },
  );
}

/// One favorite, and the buttons that change its place among the others.
class _Favorite extends StatefulWidget {
  const _Favorite({
    required this.board,
    required this.id,
    required this.onOpen,
    required this.onEarlier,
    required this.onLater,
    super.key,
  });
  final Board board;
  final String id;
  final VoidCallback onOpen;
  final VoidCallback? onEarlier;
  final VoidCallback? onLater;

  @override
  State<_Favorite> createState() => _FavoriteState();
}

class _FavoriteState extends State<_Favorite> {
  final _focus = FocusNode(canRequestFocus: false, skipTraversal: true);

  @override
  void didUpdateWidget(_Favorite oldWidget) {
    super.didUpdateWidget(oldWidget);
    // The button just used turns off when the first or last place is
    // reached. A keyboard then goes on from the other one.
    if (!_focus.hasFocus) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final focused = FocusManager.instance.primaryFocus;
      if (mounted && focused != null && !focused.canRequestFocus) {
        _focus.traversalDescendants.last.requestFocus();
      }
    });
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final messages = context.messages;
    final board = widget.board;
    final id = widget.id;
    final choice = board.byId(id)!;
    final name = ChoiceText(messages, board).name(choice);
    return Focus(
      focusNode: _focus,
      includeSemantics: false,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ChoiceRow(
              key: Key('favorites-row-$id'),
              board: board,
              choice: choice,
              position: board.favoriteIds.indexOf(id) + 1,
              count: board.favoriteIds.length,
              showsPlace: true,
              onOpen: widget.onOpen,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              children: [
                _MoveButton(
                  key: Key('favorites-earlier-$id'),
                  icon: Icons.arrow_upward_rounded,
                  label: messages.favoriteEarlier,
                  semanticLabel: messages.favoriteMoveEarlier(name),
                  onPressed: widget.onEarlier,
                ),
                _MoveButton(
                  key: Key('favorites-later-$id'),
                  icon: Icons.arrow_downward_rounded,
                  label: messages.favoriteLater,
                  semanticLabel: messages.favoriteMoveLater(name),
                  onPressed: widget.onLater,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// A small button that tells screen readers what it moves.
class _MoveButton extends StatelessWidget {
  const _MoveButton({
    required this.icon,
    required this.label,
    required this.semanticLabel,
    required this.onPressed,
    super.key,
  });
  final IconData icon;
  final String label;
  final String semanticLabel;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    enabled: onPressed != null,
    label: semanticLabel,
    onTap: onPressed,
    excludeSemantics: true,
    child: CaregiverSmallButton(icon: icon, label: label, onPressed: onPressed),
  );
}
