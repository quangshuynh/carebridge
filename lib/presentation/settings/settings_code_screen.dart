import 'package:material_ui/material_ui.dart';

import '../../application/settings_code_controller.dart';
import '../care_bridge_theme.dart';
import '../caregiver_route.dart';
import '../messages.dart';
import '../widgets/caregiver_widgets.dart';
import 'code_pad.dart';
import 'forgotten_code_screen.dart';

/// Turns on, changes, or turns off the code asked for before settings open.
class SettingsCodeScreen extends StatefulWidget {
  const SettingsCodeScreen({required this.settingsCode, super.key});
  final SettingsCodeController settingsCode;

  @override
  State<SettingsCodeScreen> createState() => _SettingsCodeScreenState();
}

class _SettingsCodeScreenState extends State<SettingsCodeScreen> {
  /// What was done last, and whether it failed.
  (String, {bool isProblem})? _outcome;

  Future<void> _enterNew() async {
    setState(() => _outcome = null);
    await Navigator.of(context).push(
      caregiverRoute<void>(
        context,
        (context) => NewSettingsCodeScreen(
          settingsCode: widget.settingsCode,
          onDone: (done) {
            if (mounted) setState(() => _outcome = (done, isProblem: false));
          },
        ),
      ),
    );
  }

  Future<void> _turnOff() async {
    final messages = context.messages;
    if (!await confirmTurnOffCode(context)) return;
    final isOff = await widget.settingsCode.turnOff();
    if (!mounted) return;
    setState(
      () => _outcome = isOff
          ? (messages.codeTurnedOff, isProblem: false)
          : (messages.codeRemoveFailed, isProblem: true),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.settingsCode,
    builder: (context, _) {
      final messages = context.messages;
      final body = caregiverBodyStyle(context);
      final isOn = widget.settingsCode.isOn;
      return CaregiverScaffold(
        title: messages.codeTitle,
        listKey: const Key('settings-code-list'),
        status: switch (_outcome) {
          null => null,
          (final message, :final isProblem) => CaregiverStatus(
            key: const Key('settings-code-status'),
            message: message,
            isProblem: isProblem,
          ),
        },
        children: [
          Text(
            messages.codeIntro(ForgottenCodeScreen.holdSeconds),
            style: body,
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Icon(
                isOn ? Icons.lock_rounded : Icons.lock_open_rounded,
                color: CareBridgePalette.of(context).ink,
                size: 32,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  isOn ? messages.codeOn : messages.codeOff,
                  key: const Key('settings-code-state'),
                  style: body.copyWith(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          CaregiverButton(
            key: const Key('settings-code-enter'),
            icon: Icons.pin_rounded,
            label: isOn ? messages.codeChange : messages.codeTurnOn,
            onPressed: _enterNew,
          ),
          if (isOn) ...[
            const SizedBox(height: 12),
            CaregiverButton(
              key: const Key('settings-code-off'),
              icon: Icons.lock_open_rounded,
              label: messages.codeTurnOff,
              onPressed: _turnOff,
            ),
          ],
          const SizedBox(height: 24),
          Text(messages.codeKept, style: body),
          const SizedBox(height: 12),
          Text(
            messages.codeIfForgotten(
              messages.codeForgotten,
              ForgottenCodeScreen.holdSeconds,
            ),
            style: body,
          ),
        ],
      );
    },
  );
}

/// Asks for a new code twice, so a slip is noticed, turns it on, and closes.
class NewSettingsCodeScreen extends StatefulWidget {
  const NewSettingsCodeScreen({
    required this.settingsCode,
    required this.onDone,
    super.key,
  });
  final SettingsCodeController settingsCode;

  /// Told what was done, also when someone went back while it was being saved.
  final ValueChanged<String> onDone;

  @override
  State<NewSettingsCodeScreen> createState() => _NewSettingsCodeScreenState();
}

class _NewSettingsCodeScreenState extends State<NewSettingsCodeScreen> {
  /// The code entered the first time.
  String? _first;

  Future<String?> _enter(String digits) async {
    final messages = context.messages;
    if (_first == null || digits != _first) {
      final isRepeat = _first != null;
      setState(() => _first = isRepeat ? null : digits);
      return isRepeat ? messages.codeDifferent : null;
    }
    final done = widget.settingsCode.isOn
        ? messages.codeChanged
        : messages.codeTurnedOn;
    if (!await widget.settingsCode.turnOn(digits)) {
      return messages.codeSaveFailed;
    }
    widget.onDone(done);
    if (mounted) closePage<void>(context);
    return null;
  }

  @override
  Widget build(BuildContext context) => CodePadPage(
    prompt: _first == null
        ? context.messages.codeNew
        : context.messages.codeRepeat,
    leaveIcon: Icons.close_rounded,
    leaveLabel: context.messages.cancel,
    onEntered: _enter,
  );
}
