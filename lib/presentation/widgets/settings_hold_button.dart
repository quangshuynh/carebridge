import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../care_bridge_theme.dart';
import '../messages.dart';
import '../preferences_scope.dart';
import 'focus_ring.dart';
import 'press_detector.dart';

/// Opens settings only when it is held on purpose, by a finger or by a key,
/// so a tap or a resting hand on the board cannot leave it. Screen readers
/// open it with their own long-press action.
class SettingsHoldButton extends StatefulWidget {
  const SettingsHoldButton({required this.onOpen, super.key});
  final VoidCallback onOpen;

  /// How much longer it is held than a choice.
  static const holdDuration = Duration(seconds: 1);
  static const size = 56.0;

  @override
  State<SettingsHoldButton> createState() => _SettingsHoldButtonState();
}

class _SettingsHoldButtonState extends State<SettingsHoldButton> {
  static final _keys = {
    LogicalKeyboardKey.enter,
    LogicalKeyboardKey.numpadEnter,
    LogicalKeyboardKey.space,
    LogicalKeyboardKey.select,
  };

  Timer? _keyHold;

  Duration get _duration =>
      PreferencesScope.of(context).touch.hold.duration +
      SettingsHoldButton.holdDuration;

  @override
  void dispose() {
    _keyHold?.cancel();
    super.dispose();
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (!_keys.contains(event.logicalKey)) return KeyEventResult.ignored;
    if (event is KeyRepeatEvent) return KeyEventResult.handled;
    // Another key starts again, so letting go of either ends it.
    _keyHold?.cancel();
    if (event is KeyDownEvent) _keyHold = Timer(_duration, widget.onOpen);
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    const size = SettingsHoldButton.size;
    final palette = CareBridgePalette.of(context);
    final showsProgress = !MediaQuery.disableAnimationsOf(context);
    return Semantics(
      button: true,
      label: context.messages.settingsTitle,
      onLongPress: widget.onOpen,
      onLongPressHint: context.messages.settingsOpenHint,
      excludeSemantics: true,
      child: FocusRing(
        radius: size / 2,
        child: Focus(
          includeSemantics: false,
          onKeyEvent: _onKey,
          onFocusChange: (hasFocus) {
            if (!hasFocus) _keyHold?.cancel();
          },
          child: PressDetector(
            hold: _duration,
            onPressed: widget.onOpen,
            builder: (context, progress) => Container(
              key: const Key('settings-button'),
              width: size,
              height: size,
              decoration: BoxDecoration(
                color: palette.surface,
                shape: BoxShape.circle,
                border: Border.all(
                  color: palette.isHighContrast
                      ? palette.outline
                      : palette.idleBorder,
                  width: palette.idleBorderWidth,
                ),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Icon(
                    Icons.settings_rounded,
                    color: palette.outline,
                    size: size * 0.55,
                  ),
                  // Shows someone who only touched it that it is to be held.
                  Positioned.fill(
                    child: AnimatedBuilder(
                      animation: progress,
                      builder: (context, _) => CircularProgressIndicator(
                        value: showsProgress
                            ? progress.value
                            : progress.value.ceilToDouble(),
                        strokeWidth: 5,
                        strokeAlign: BorderSide.strokeAlignInside,
                        color: palette.outline,
                        backgroundColor: Colors.transparent,
                      ),
                    ),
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
