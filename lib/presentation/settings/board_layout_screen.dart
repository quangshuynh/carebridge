import 'package:material_ui/material_ui.dart';

import '../../application/care_bridge.dart';
import '../../domain/board/board.dart';
import '../../l10n/app_localizations.dart';
import '../messages.dart';
import '../widgets/board_edit_status.dart';
import '../widgets/caregiver_widgets.dart';

/// How many choices one board shows at once, and its extra buttons. Changes
/// are saved at once.
class BoardLayoutScreen extends StatelessWidget {
  const BoardLayoutScreen({
    required this.app,
    required this.boardId,
    super.key,
  });
  final CareBridge app;
  final String boardId;

  Future<void> _change(BoardOptions Function(BoardOptions options) change) =>
      app.library.edit(
        boardId,
        (board) => board.withOptions(change(board.options)),
      );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: app.library,
    builder: (context, _) {
      final messages = context.messages;
      final body = caregiverBodyStyle(context);
      final library = app.library.library;
      final board = library.byId(boardId);
      return CaregiverScaffold(
        title: messages.layoutTitle,
        listKey: const Key('layout-list'),
        status: boardEditStatus(
          context,
          app.library,
          key: const Key('layout-status'),
          saved: boardId == library.activeId
              ? null
              : messages.boardSavedNotInUse,
        ),
        children: [
          // Undoing may take the board itself away.
          if (board == null)
            Text(
              messages.boardGone,
              key: const Key('layout-board-gone'),
              style: body,
            )
          else ...[
            if (library.boards.length > 1) ...[
              Text(
                messages.layoutOf(board.name),
                key: const Key('layout-board'),
                style: body.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 24),
            ],
            CaregiverSection(
              title: messages.layoutPageTitle,
              help: messages.layoutPageHelp,
              children: [
                CaregiverOptions(
                  name: 'layout-page-size',
                  options: [
                    CaregiverOption<int?>(
                      null,
                      messages.layoutAllAtOnce,
                      id: 'all',
                    ),
                    for (final size in BoardOptions.pageSizes)
                      CaregiverOption<int?>(size, '$size'),
                  ],
                  selected: board.options.choicesPerPage,
                  onSelect: (size) =>
                      _change((options) => options.withChoicesPerPage(size)),
                ),
                CaregiverSwitch(
                  name: 'layout-keep-places',
                  icon: Icons.push_pin_rounded,
                  title: messages.layoutKeepPlaces,
                  help: messages.layoutKeepPlacesHelp,
                  value: board.options.keepsPlaces,
                  onChanged: (value) => _change(
                    (options) => options.copyWith(keepsPlaces: value),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 32),
            CaregiverSection(
              title: messages.layoutButtonsTitle,
              children: [
                CaregiverSwitch(
                  name: 'layout-favorites',
                  icon: Icons.star_rounded,
                  title: messages.layoutFavorites,
                  help: messages.layoutFavoritesHelp,
                  value: board.options.showsFavorites,
                  onChanged: (value) => _change(
                    (options) => options.copyWith(showsFavorites: value),
                  ),
                ),
                CaregiverSwitch(
                  name: 'layout-recent',
                  icon: Icons.history_rounded,
                  title: messages.layoutRecent,
                  help: messages.layoutRecentHelp,
                  value: board.options.showsRecent,
                  onChanged: (value) => _change(
                    (options) => options.copyWith(showsRecent: value),
                  ),
                ),
                CaregiverSwitch(
                  name: 'layout-clear',
                  icon: Icons.backspace_outlined,
                  title: messages.layoutClear,
                  help: messages.layoutClearHelp,
                  value: board.options.showsClear,
                  onChanged: (value) =>
                      _change((options) => options.copyWith(showsClear: value)),
                ),
              ],
            ),
          ],
          const SizedBox(height: 32),
          CaregiverButton(
            key: const Key('layout-back-to-board'),
            icon: Icons.arrow_back_rounded,
            label: messages.backToBoard,
            filled: true,
            onPressed: () => goBackToBoard(context),
          ),
        ],
      );
    },
  );
}

/// How a board is laid out in a few words, for a link to this page.
String layoutSummary(AppLocalizations messages, BoardOptions options) =>
    switch (options.choicesPerPage) {
      null => messages.layoutAllAtOnce,
      final count => messages.layoutOnOnePage(count),
    };
