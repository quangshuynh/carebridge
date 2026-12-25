import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../../application/settings_code_controller.dart';
import '../care_bridge_theme.dart';
import '../caregiver_route.dart';
import '../messages.dart';
import '../widgets/caregiver_widgets.dart';
import '../widgets/fitted_text.dart';
import '../widgets/focus_ring.dart';

/// Asks before the code is turned off.
Future<bool> confirmTurnOffCode(BuildContext context) {
  final messages = context.messages;
  return confirmCaregiverAction(
    context,
    dialogKey: const Key('code-off-confirmation'),
    title: messages.codeTurnOffTitle,
    message: messages.codeTurnOffBody,
    cancelLabel: messages.codeTurnOffCancel,
    confirmLabel: messages.codeTurnOff,
    cancelKey: const Key('code-off-cancel'),
    confirmKey: const Key('code-off-confirm'),
  );
}

/// The way into settings without the code: a hold too long to happen by
/// accident. Closes with true once settings may open.
class ForgottenCodeScreen extends StatelessWidget {
  const ForgottenCodeScreen({required this.settingsCode, super.key});
  final SettingsCodeController settingsCode;

  static const holdSeconds = 10;

  Future<void> _remove(BuildContext context) async {
    // Settings open even when the device could not remove the code, so
    // nobody is locked out.
    await settingsCode.turnOff();
    if (context.mounted) closePage(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final messages = context.messages;
    return CaregiverScaffold(
      title: messages.codeForgotten,
      listKey: const Key('code-forgotten-list'),
      children: [
        Text(
          messages.codeForgottenBody(holdSeconds),
          style: caregiverBodyStyle(context),
        ),
        const SizedBox(height: 24),
        _HoldButton(
          key: const Key('code-hold'),
          seconds: holdSeconds,
          onHeld: () => _remove(context),
          onAsk: () async {
            final confirmed = await confirmTurnOffCode(context);
            if (confirmed && context.mounted) await _remove(context);
          },
        ),
      ],
    );
  }
}

/// A button that acts only after it was held for [seconds]. A screen reader
/// or a keyboard, which cannot hold it, uses [onAsk] instead.
class _HoldButton extends StatefulWidget {
  const _HoldButton({
    required this.seconds,
    required this.onHeld,
    required this.onAsk,
    super.key,
  });
  final int seconds;
  final VoidCallback onHeld;
  final VoidCallback onAsk;

  @override
  State<_HoldButton> createState() => _HoldButtonState();
}

class _HoldButtonState extends State<_HoldButton> {
  /// How far a finger may slide off the button and still hold it.
  static const _slack = 32.0;

  int? _pointer;
  int _heldFor = 0;
  Timer? _timer;

  void _start(PointerDownEvent event) {
    if (_pointer != null) return;
    setState(() => _pointer = event.pointer);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _count());
  }

  void _count() {
    setState(() => _heldFor++);
    if (_heldFor < widget.seconds) return;
    _timer?.cancel();
    widget.onHeld();
  }

  void _stop(PointerEvent event) {
    if (event.pointer != _pointer) return;
    _timer?.cancel();
    setState(() {
      _pointer = null;
      _heldFor = 0;
    });
  }

  void _follow(PointerMoveEvent event) {
    final area = (Offset.zero & context.size!).inflate(_slack);
    if (!area.contains(event.localPosition)) _stop(event);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final messages = context.messages;
    final palette = CareBridgePalette.of(context);
    final isHeld = _pointer != null;
    return Semantics(
      button: true,
      label: messages.codeHold,
      onTap: widget.onAsk,
      excludeSemantics: true,
      child: FocusRing(
        child: FocusableActionDetector(
          actions: {
            ActivateIntent: CallbackAction<ActivateIntent>(
              onInvoke: (_) => widget.onAsk(),
            ),
          },
          child: Listener(
            onPointerDown: _start,
            onPointerMove: _follow,
            onPointerUp: _stop,
            onPointerCancel: _stop,
            child: RawGestureDetector(
              // Holding never scrolls the page.
              gestures: {
                EagerGestureRecognizer:
                    GestureRecognizerFactoryWithHandlers<
                      EagerGestureRecognizer
                    >(EagerGestureRecognizer.new, (_) {}),
              },
              child: Container(
                height: 144,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: palette.surface,
                  borderRadius: BorderRadius.circular(20),
                ),
                foregroundDecoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  border: Border.fromBorderSide(caregiverBorder(palette)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    LinearProgressIndicator(
                      value: _heldFor / widget.seconds,
                      minHeight: 28,
                      color: palette.selectedSurface,
                      backgroundColor: palette.idleVisual,
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Center(
                          child: FittedText(
                            isHeld
                                ? messages.codeHoldLeft(
                                    widget.seconds - _heldFor,
                                  )
                                : messages.codeHold,
                            style: caregiverTitleStyle(context),
                            minFontSize: 18,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
