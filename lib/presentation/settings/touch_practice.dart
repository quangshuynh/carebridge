import 'package:flutter/gestures.dart' show DeviceGestureSettings;
import 'package:material_ui/material_ui.dart';

import '../../application/board_controller.dart';
import '../../application/care_bridge.dart';
import '../../domain/board/board.dart';
import '../../domain/board/board_choice.dart';
import '../../domain/vocabulary/ready_made_boards.dart';
import '../messages.dart';
import '../widgets/caregiver_widgets.dart';
import '../widgets/communication_choice_card.dart';

/// One choice to try the touch settings on, silently, with how many times it
/// was chosen. Only for as long as the page is open: nothing is remembered.
class TouchPractice extends StatefulWidget {
  const TouchPractice({required this.app, super.key});
  final CareBridge app;

  @override
  State<TouchPractice> createState() => _TouchPracticeState();
}

class _TouchPracticeState extends State<TouchPractice> {
  late final BoardController _controller = widget.app.previewOf(
    _practiceBoard(widget.app.library.active),
    speaks: false,
  );

  /// A board with only the first choice that says something, so a familiar
  /// picture is what is tried.
  static Board _practiceBoard(Board board) {
    bool isSuitable(BoardChoice choice) =>
        choice.isVisible && choice.isSpoken && !choice.opensFolder;
    final choice =
        board.everyChoice.where(isSuitable).firstOrNull ??
        ReadyMadeBoards.originalChoices().first;
    return Board(
      id: board.id,
      name: board.name,
      languages: board.languages,
      choices: [choice],
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _controller,
    builder: (context, _) {
      final messages = context.messages;
      final Board(:choices, :languages) = _controller.board;
      final count = messages.touchTried(_controller.sessionEvents.length);
      return CaregiverSection(
        title: messages.touchTry,
        help: messages.touchTryHelp,
        children: [
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: SizedBox.square(
              dimension: 176,
              child: MediaQuery(
                // A finger that trembles never scrolls the page from here,
                // just as it does not on the board.
                data: MediaQuery.of(context).copyWith(
                  gestureSettings: const DeviceGestureSettings(
                    touchSlop: double.infinity,
                  ),
                ),
                child: CommunicationChoiceCard(
                  choice: choices.single,
                  languages: languages.shown,
                  isSelected: _controller.message != null,
                  onActivate: () => _controller.activate(choices.single),
                ),
              ),
            ),
          ),
          Semantics(
            container: true,
            liveRegion: true,
            child: Text(
              count,
              key: const Key('touch-tried'),
              style: caregiverTitleStyle(context),
            ),
          ),
        ],
      );
    },
  );
}
