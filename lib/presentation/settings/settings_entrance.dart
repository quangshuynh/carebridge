import 'package:material_ui/material_ui.dart';

import '../../application/care_bridge.dart';
import '../caregiver_route.dart';
import '../messages.dart';
import '../settings_screen.dart';
import '../widgets/touch_guard.dart';
import 'code_pad.dart';
import 'forgotten_code_screen.dart';

/// What the settings button opens: settings or, when there is a code, the
/// page that asks for it first. Settings then take its place, so going back
/// leads to the board.
class SettingsEntrance extends StatefulWidget {
  const SettingsEntrance({required this.app, super.key});
  final CareBridge app;

  @override
  State<SettingsEntrance> createState() => _SettingsEntranceState();
}

class _SettingsEntranceState extends State<SettingsEntrance> {
  // Settled when the page opens: a code turned on in settings is asked for
  // the next time.
  late bool _isOpen = !widget.app.settingsCode.isOn;

  Future<String?> _check(String digits) async {
    if (!widget.app.settingsCode.matches(digits)) {
      return context.messages.codeWrong;
    }
    setState(() => _isOpen = true);
    return null;
  }

  Future<void> _openForgotten() async {
    final isRemoved = await Navigator.of(context).push(
      caregiverRoute<bool>(
        context,
        (context) => ForgottenCodeScreen(settingsCode: widget.app.settingsCode),
      ),
    );
    if (mounted && isRemoved == true) setState(() => _isOpen = true);
  }

  @override
  Widget build(BuildContext context) => Semantics(
    // Tells a screen reader about the page that takes the other's place.
    key: ValueKey(_isOpen),
    scopesRoute: true,
    explicitChildNodes: true,
    // It comes up right under the finger that entered the last digit.
    child: _isOpen
        ? TouchGuard(child: SettingsScreen(app: widget.app))
        : CodePadPage(
            prompt: context.messages.codeEnter,
            leaveIcon: Icons.arrow_back_rounded,
            leaveLabel: context.messages.backToBoard,
            onEntered: _check,
            onForgotten: _openForgotten,
          ),
  );
}
