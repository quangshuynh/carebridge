import 'package:material_ui/material_ui.dart';

import '../../application/board_controller.dart';
import '../../application/care_bridge.dart';
import '../../domain/board/board.dart';
import '../care_bridge_theme.dart';
import '../caregiver_route.dart';
import '../messages.dart';
import '../widgets/caregiver_widgets.dart';
import '../widgets/focus_ring.dart';
import '../widgets/settings_hold_button.dart';
import 'board_view.dart';

/// Opens a board as the communicator sees and hears it, to try out.
class TryBoardButton extends StatelessWidget {
  const TryBoardButton({required this.app, required this.boardId, super.key});
  final CareBridge app;
  final String boardId;

  @override
  Widget build(BuildContext context) => CaregiverButton(
    key: const Key('try-board'),
    icon: Icons.play_circle_outline_rounded,
    label: context.messages.previewTry,
    onPressed: () => Navigator.of(context).push(
      caregiverRoute<void>(
        context,
        (context) => BoardPreviewScreen(app: app, boardId: boardId),
      ),
    ),
  );
}

/// The whole screen as the communicator has it, with a way out where the
/// settings button is. Nothing chosen here is remembered.
class BoardPreviewScreen extends StatefulWidget {
  const BoardPreviewScreen({
    required this.app,
    required this.boardId,
    super.key,
  });
  final CareBridge app;
  final String boardId;

  @override
  State<BoardPreviewScreen> createState() => _BoardPreviewScreenState();
}

class _BoardPreviewScreenState extends State<BoardPreviewScreen> {
  late final BoardController _controller = widget.app.previewOf(
    widget.app.library.library.byId(widget.boardId) ??
        widget.app.library.active,
  );

  @override
  void dispose() {
    _controller.stopSpeech();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _controller,
    builder: (context, board) => PopScope(
      canPop: !_controller.canGoBack,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _controller.goBack();
      },
      child: board!,
    ),
    child: Semantics(
      scopesRoute: true,
      namesRoute: true,
      explicitChildNodes: true,
      label: context.messages.previewTitle,
      child: Scaffold(
        body: SafeArea(
          child: BoardView(
            controller: _controller,
            corner: _CloseButton(onPressed: () => Navigator.of(context).pop()),
          ),
        ),
      ),
    ),
  );
}

class _CloseButton extends StatelessWidget {
  const _CloseButton({required this.onPressed});
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = CareBridgePalette.of(context);
    return FocusRing(
      radius: SettingsHoldButton.size / 2,
      child: IconButton.filled(
        key: const Key('preview-close'),
        style: IconButton.styleFrom(
          backgroundColor: palette.selectedSurface,
          foregroundColor: palette.onSelectedSurface,
          fixedSize: const Size.square(SettingsHoldButton.size),
        ),
        tooltip: context.messages.previewClose,
        icon: const Icon(Icons.close_rounded, size: 32),
        onPressed: onPressed,
      ),
    );
  }
}

/// A small picture of a board's main page, just as this device shows it.
class BoardPicture extends StatefulWidget {
  const BoardPicture({required this.app, required this.board, super.key});
  final CareBridge app;
  final Board board;

  static const maxExtent = 360.0;

  @override
  State<BoardPicture> createState() => _BoardPictureState();
}

class _BoardPictureState extends State<BoardPicture> {
  late final BoardController _controller = widget.app.previewOf(widget.board);

  @override
  void didUpdateWidget(BoardPicture oldWidget) {
    super.didUpdateWidget(oldWidget);
    _controller.showBoard(widget.board);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = CareBridgePalette.of(context);
    // The screen as it is without this page's own edges and text size.
    final view = MediaQueryData.fromView(View.of(context));
    final screen = MediaQuery.of(context).copyWith(
      size: view.size,
      padding: view.padding,
      viewPadding: view.viewPadding,
      textScaler: view.textScaler,
    );
    return Semantics(
      image: true,
      label: context.messages.previewPicture,
      excludeSemantics: true,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: BoardPicture.maxExtent,
            maxHeight: BoardPicture.maxExtent,
          ),
          child: AspectRatio(
            aspectRatio: view.size.aspectRatio,
            child: Container(
              key: const Key('board-picture'),
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: palette.background,
                borderRadius: BorderRadius.circular(16),
              ),
              foregroundDecoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: palette.outline, width: 3),
              ),
              child: FittedBox(
                child: SizedBox.fromSize(
                  size: view.size,
                  child: MediaQuery(
                    data: screen,
                    child: IgnorePointer(
                      child: ExcludeFocus(
                        child: SafeArea(
                          child: BoardView(
                            controller: _controller,
                            corner: SettingsHoldButton(onOpen: () {}),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
