import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../application/board_controller.dart';
import '../application/care_bridge.dart';
import 'board/board_view.dart';
import 'care_bridge_theme.dart';
import 'caregiver_route.dart';
import 'settings/settings_entrance.dart';
import 'widgets/settings_hold_button.dart';

/// The first and, for the communicator, only screen.
class CommunicationBoardScreen extends StatelessWidget {
  const CommunicationBoardScreen({required this.app, super.key});
  final CareBridge app;

  BoardController get controller => app.board;

  /// Leaving the board stops speech, like leaving the app, so a phrase never
  /// plays over settings or late after returning. The selection is kept.
  /// A repeated request while settings is already opening is ignored.
  Future<void> _openSettings(BuildContext context) async {
    if (ModalRoute.of(context)?.isCurrent == false) return;
    controller.stopSpeech();
    app.backup?.clearOutcome();
    app.library.beginVisit();
    await Navigator.of(context).push(
      caregiverRoute<void>(context, (context) => SettingsEntrance(app: app)),
    );
  }

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    // The clock and battery of the device, on CareBridge's own background.
    value: CareBridgePalette.of(context).isDark
        ? SystemUiOverlayStyle.light
        : SystemUiOverlayStyle.dark,
    child: ListenableBuilder(
      listenable: controller,
      // The device's own way back leaves a folder before it leaves CareBridge.
      builder: (context, board) => PopScope(
        canPop: !controller.canGoBack,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) controller.goBack();
        },
        child: board!,
      ),
      child: Scaffold(
        body: SafeArea(
          child: BoardView(
            controller: controller,
            corner: Builder(
              builder: (context) =>
                  SettingsHoldButton(onOpen: () => _openSettings(context)),
            ),
          ),
        ),
      ),
    ),
  );
}
