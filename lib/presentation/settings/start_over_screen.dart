import 'package:material_ui/material_ui.dart';

import '../../application/care_bridge.dart';
import '../../domain/preferences/preferences.dart';
import '../messages.dart';
import '../widgets/board_edit_status.dart';
import '../widgets/caregiver_widgets.dart';
import 'board_summary.dart';

/// What was done last on [StartOverScreen], other than to the boards.
enum _Outcome { reset, undone, notSaved, notErased }

/// Three separate ways to start over. Each says what it changes, and asks
/// first.
class StartOverScreen extends StatefulWidget {
  const StartOverScreen({required this.app, super.key});
  final CareBridge app;

  @override
  State<StartOverScreen> createState() => _StartOverScreenState();
}

class _StartOverScreenState extends State<StartOverScreen> {
  _Outcome? _outcome;

  /// The preferences before they went back to standard, until they are back.
  Preferences? _previous;

  CareBridge get _app => widget.app;

  /// Forgets what the action before said.
  void _show(_Outcome? outcome) {
    _app.library.clearResult();
    setState(() => _outcome = outcome);
  }

  Future<void> _resetBoards() async {
    final messages = context.messages;
    final confirmed = await confirmCaregiverAction(
      context,
      dialogKey: const Key('reset-boards-confirmation'),
      title: messages.resetBoardsConfirmTitle,
      message: messages.resetBoardsConfirmBody(
        boardsText(messages, _app.library.library),
      ),
      cancelLabel: messages.resetCancel,
      confirmLabel: messages.resetBoardsConfirm,
      cancelKey: const Key('reset-boards-cancel'),
      confirmKey: const Key('reset-boards-confirm'),
    );
    if (!confirmed || !mounted) return;
    _show(null);
    await _app.library.startOver();
  }

  Future<void> _resetPreferences() async {
    final messages = context.messages;
    final confirmed = await confirmCaregiverAction(
      context,
      dialogKey: const Key('reset-preferences-confirmation'),
      title: messages.resetPreferencesConfirmTitle,
      message: messages.resetPreferencesConfirmBody,
      cancelLabel: messages.resetCancel,
      confirmLabel: messages.resetPreferences,
      cancelKey: const Key('reset-preferences-cancel'),
      confirmKey: const Key('reset-preferences-confirm'),
    );
    if (!confirmed || !mounted) return;
    final now = _app.preferences.preferences;
    final standard = now.startedOver;
    await _use(
      standard,
      outcome: _Outcome.reset,
      previous: now == standard ? _previous : now,
    );
  }

  /// Uses [preferences] once they are saved. Undo then goes to [previous].
  Future<void> _use(
    Preferences preferences, {
    required _Outcome outcome,
    required Preferences? previous,
  }) async {
    try {
      await _app.preferences.replaceWith(preferences);
    } catch (_) {
      if (mounted) _show(_Outcome.notSaved);
      return;
    }
    if (!mounted) return;
    _previous = previous;
    _show(outcome);
  }

  Future<void> _eraseEverything() async {
    final messages = context.messages;
    final confirmed = await confirmCaregiverAction(
      context,
      dialogKey: const Key('erase-confirmation'),
      title: messages.resetEverythingConfirmTitle,
      message: messages.resetEverythingConfirmBody(
        boardsText(messages, _app.library.library),
      ),
      cancelLabel: messages.resetEverythingCancel,
      confirmLabel: messages.resetEverything,
      cancelKey: const Key('erase-cancel'),
      confirmKey: const Key('erase-confirm'),
    );
    if (!confirmed) return;
    final isAllGone = await _app.eraseEverything();
    if (!mounted) return;
    if (isAllGone) return goBackToBoard(context);
    _previous = null;
    _show(_Outcome.notErased);
  }

  Widget? _status(BuildContext context) {
    final messages = context.messages;
    const key = Key('start-over-status');
    final (message, isProblem) = switch (_outcome) {
      null => (null, false),
      _Outcome.reset => (messages.resetPreferencesDone, false),
      _Outcome.undone => (messages.resetPreferencesUndone, false),
      _Outcome.notSaved => (messages.editSaveFailed, true),
      _Outcome.notErased => (messages.resetEverythingFailed, true),
    };
    if (message == null) {
      return boardEditStatus(context, _app.library, key: key);
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Flexible(
          child: CaregiverStatus(
            key: key,
            message: message,
            isProblem: isProblem,
          ),
        ),
        if (_previous case final previous?) ...[
          const SizedBox(height: 12),
          CaregiverSmallButton(
            key: const Key('reset-preferences-undo'),
            icon: Icons.undo_rounded,
            label: messages.editUndo,
            onPressed: () =>
                _use(previous, outcome: _Outcome.undone, previous: null),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _app.library,
    builder: (context, _) {
      final messages = context.messages;
      return CaregiverScaffold(
        title: messages.resetTitle,
        listKey: const Key('start-over-list'),
        status: _status(context),
        children: [
          CaregiverButton(
            key: const Key('start-over-back-to-board'),
            icon: Icons.arrow_back_rounded,
            label: messages.backToBoard,
            filled: true,
            onPressed: () => goBackToBoard(context),
          ),
          const SizedBox(height: 16),
          Text(messages.resetIntro, style: caregiverBodyStyle(context)),
          const SizedBox(height: 48),
          CaregiverSection(
            title: messages.resetBoardsTitle,
            help: messages.resetBoardsHelp,
            children: [
              CaregiverButton(
                key: const Key('reset-boards'),
                icon: Icons.settings_backup_restore_rounded,
                label: messages.resetBoards,
                onPressed: _resetBoards,
              ),
            ],
          ),
          const SizedBox(height: 48),
          CaregiverSection(
            title: messages.resetPreferencesTitle,
            help: messages.resetPreferencesHelp,
            children: [
              CaregiverButton(
                key: const Key('reset-preferences'),
                icon: Icons.tune_rounded,
                label: messages.resetPreferences,
                onPressed: _resetPreferences,
              ),
            ],
          ),
          const SizedBox(height: 48),
          CaregiverSection(
            title: messages.resetEverythingTitle,
            help: messages.resetEverythingHelp,
            children: [
              CaregiverButton(
                key: const Key('erase-everything'),
                icon: Icons.delete_forever_rounded,
                label: messages.resetEverything,
                onPressed: _eraseEverything,
              ),
            ],
          ),
        ],
      );
    },
  );
}
