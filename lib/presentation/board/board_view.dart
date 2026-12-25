import 'dart:math' as math;

import 'package:flutter/gestures.dart' show DeviceGestureSettings;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../application/board_controller.dart';
import '../../domain/board/board.dart';
import '../../domain/board/board_choice.dart';
import '../../domain/board/board_page.dart';
import '../../domain/preferences/preferences.dart';
import '../../l10n/app_localizations.dart';
import '../messages.dart';
import '../preferences_scope.dart';
import '../widgets/communication_choice_card.dart';
import '../widgets/communication_confirmation.dart';
import '../widgets/focus_ring.dart';
import '../widgets/press_detector.dart';
import '../widgets/touch_gate.dart';
import 'board_buttons.dart';
import 'board_plan.dart';
import 'choice_grid.dart';

/// The board: what was chosen, the choices on the open page, the quick
/// answers, and its buttons.
class BoardView extends StatelessWidget {
  const BoardView({required this.controller, required this.corner, super.key});
  final BoardController controller;

  /// Sits away from the choices: the button that opens settings.
  final Widget corner;

  /// How far a finger may move on a choice before the board scrolls instead,
  /// in a window too small for it. Hands may tremble, and slide as they tap.
  static const _tapSlop = 30.0;
  static const _holdSlop = 60.0;

  void _onEscape() =>
      controller.isSpeaking ? controller.stopSpeech() : controller.goBack();

  @override
  Widget build(BuildContext context) {
    final isTablet = MediaQuery.sizeOf(context).shortestSide >= 600;
    final Preferences(:display, :touch) = PreferencesScope.of(context);
    final board = CallbackShortcuts(
      bindings: {const SingleActivator(LogicalKeyboardKey.escape): _onEscape},
      // Hears keys before anything on the board has been moved to.
      child: Focus(
        autofocus: true,
        skipTraversal: true,
        includeSemantics: false,
        onKeyEvent: (_, event) {
          // A key or switch that is held down counts once, or a folder would
          // open and its first choice be said as well.
          if (event is KeyRepeatEvent) return KeyEventResult.handled;
          if (event is KeyDownEvent) PressDetector.noteKey();
          return KeyEventResult.ignored;
        },
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1200),
            child: Padding(
              padding: EdgeInsets.all(isTablet ? 24 : 16),
              child: ListenableBuilder(
                listenable: controller,
                builder: (context, _) => LayoutBuilder(
                  builder: (context, constraints) => _BoardLayout(
                    controller: controller,
                    corner: corner,
                    area: constraints.biggest,
                    spacing: isTablet ? 20 : 12,
                    showsMessage: display.showsMessage,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(
        gestureSettings: DeviceGestureSettings(
          touchSlop: touch.hold == HoldTime.none ? _tapSlop : _holdSlop,
        ),
      ),
      child: board,
    );
  }
}

class _BoardLayout extends StatelessWidget {
  const _BoardLayout({
    required this.controller,
    required this.corner,
    required this.area,
    required this.spacing,
    required this.showsMessage,
  });
  final BoardController controller;
  final Widget corner;
  final Size area;
  final double spacing;
  final bool showsMessage;

  @override
  Widget build(BuildContext context) {
    final board = controller.board;
    final languages = board.languages.shown;
    final selectedId = controller.message?.choice.id;
    final plan = BoardPlan.of(
      board,
      area: area,
      spacing: spacing,
      showsMessage: showsMessage,
    );
    final BoardPlan(:frame, :buttons) = plan;
    final slots = controller.slots;
    final layout = plan.layoutFor(slots.length);
    final places = math.max(1, layout.places);
    final turns = plan.turns ? math.max(1, (slots.length / places).ceil()) : 1;
    final turn = math.min(controller.turnedTo, turns - 1);
    final quickAnswers = board.slotsIn(BoardPlace.quickAnswers);
    bool isSettling() => controller.isSettling;

    final parts = Stack(
      children: [
        Positioned.fromRect(
          rect: frame.message,
          child: _Order(
            5,
            child: showsMessage
                ? CommunicationConfirmation(
                    message: controller.message,
                    language: languages.first,
                    direction:
                        frame.message.height < 110 ||
                            frame.message.width > frame.message.height * 2
                        ? Axis.horizontal
                        : Axis.vertical,
                    onStop: controller.isSpeaking
                        ? controller.stopSpeech
                        : null,
                  )
                : HiddenConfirmation(
                    message: controller.message,
                    language: languages.first,
                    onStop: controller.isSpeaking
                        ? controller.stopSpeech
                        : null,
                  ),
          ),
        ),
        Positioned.fromRect(
          rect: frame.corner,
          child: _Order(4, child: corner),
        ),
        Positioned.fromRect(
          rect: frame.grid,
          child: _Order(
            1,
            child: ChoiceGrid(
              page: (controller.visit, turn),
              slots: slots.skip(turn * places).take(places).toList(),
              languages: languages,
              selectedId: selectedId,
              spacing: spacing,
              isSettling: isSettling,
              onActivate: controller.activate,
              whenEmpty: (
                languages.first,
                _whenEmpty(boardMessages(languages.first)),
              ),
              layout: layout,
            ),
          ),
        ),
        for (final (i, choice as BoardChoice) in quickAnswers.indexed)
          Positioned.fromRect(
            key: ValueKey(choice.id),
            rect: frame.quickAnswers[i],
            child: _Order(
              2,
              child: CommunicationChoiceCard(
                choice: choice,
                languages: languages,
                isSelected: choice.id == selectedId,
                onActivate: () => controller.activate(choice),
              ),
            ),
          ),
        for (final (i, button) in buttons.indexed)
          Positioned.fromRect(
            key: ValueKey(button),
            rect: frame.buttons[i],
            child: _Order(
              3,
              child: TouchGate(
                // Clearing the message is no part of the page.
                isClosed: button == BoardButton.clear
                    ? () => false
                    : isSettling,
                child: BoardButtonView(
                  button: button,
                  controller: controller,
                  turn: turn,
                  turns: turns,
                ),
              ),
            ),
          ),
      ],
    );
    final content = FocusTraversalGroup(
      policy: OrderedTraversalPolicy(),
      child: parts,
    );
    if (frame.size.height <= area.height + 0.5) return content;
    return RingClip(
      child: SingleChildScrollView(
        physics: const ClampingScrollPhysics(),
        clipBehavior: Clip.none,
        child: SizedBox.fromSize(size: frame.size, child: content),
      ),
    );
  }

  String _whenEmpty(AppLocalizations messages) =>
      switch (controller.page.kind) {
        BoardPageKind.favorites => messages.boardNoFavorites,
        BoardPageKind.recent => messages.boardNoRecent,
        _ => messages.boardNothingHere,
      };
}

/// Where a keyboard or switch comes to a part of the board: the choices
/// first, wherever they are on the screen.
class _Order extends StatelessWidget {
  const _Order(this.order, {required this.child});
  final double order;
  final Widget child;

  @override
  Widget build(BuildContext context) => FocusTraversalOrder(
    order: NumericFocusOrder(order),
    child: FocusTraversalGroup(child: child),
  );
}
