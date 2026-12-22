import 'package:material_ui/material_ui.dart';

import '../application/board_backup_controller.dart';
import '../domain/backup/backup.dart';
import '../domain/board/board.dart';
import '../domain/board/board_library.dart';
import '../domain/board/media_ref.dart';
import '../domain/preferences/preferences.dart';
import '../l10n/app_localizations.dart';
import 'care_bridge_theme.dart';
import 'messages.dart';
import 'widgets/caregiver_widgets.dart';

/// The words shown for each backup outcome. Every failure says that nothing
/// changed, because nothing does.
String backupOutcomeMessage(
  AppLocalizations messages,
  BackupOutcome outcome, {
  BackupProblem? problem,
  int leftOut = 0,
}) {
  switch (outcome) {
    case BackupOutcome.exported:
      return leftOut == 0
          ? messages.backupExported
          : '${messages.backupExported} ${messages.backupLeftOut(leftOut)}';
    case BackupOutcome.exportCancelled:
      return messages.backupExportCancelled;
    case BackupOutcome.exportFailed:
      return messages.backupExportFailed;
    case BackupOutcome.exportTooLarge:
      return messages.backupExportTooLarge;
    case BackupOutcome.imported:
      return messages.backupImported;
    case BackupOutcome.importedWithoutChoices:
      return messages.backupImportedWithoutChoices;
    case BackupOutcome.importUndone:
      return messages.backupImportUndone;
    case BackupOutcome.importUndoFailed:
      return messages.editSaveFailed;
    case BackupOutcome.importCancelled:
      return messages.backupImportCancelled;
    case BackupOutcome.importUnreadable:
      return messages.backupImportUnreadable;
    case BackupOutcome.importFailed:
      return messages.backupImportFailed;
    case BackupOutcome.importRejected:
      return switch (problem) {
        BackupProblem.tooLarge => messages.backupTooLarge,
        BackupProblem.newerVersion => messages.backupNewerVersion,
        BackupProblem.invalidContent => messages.backupDamaged,
        BackupProblem.notBackup || null => messages.backupNotBackup,
      };
  }
}

/// Export and import for caregivers, below the other settings. Only shown in
/// settings, never on the board.
class BackupSettingsSection extends StatelessWidget {
  const BackupSettingsSection({
    required this.controller,
    required this.textStyle,
    super.key,
  });
  final BoardBackupController controller;
  final TextStyle textStyle;

  Future<void> _import(BuildContext context) async {
    final backup = await controller.chooseImport();
    if (backup == null) return;
    var confirmed = false;
    try {
      if (context.mounted) {
        confirmed =
            await showDialog<bool>(
              context: context,
              animationStyle: MediaQuery.disableAnimationsOf(context)
                  ? AnimationStyle.noAnimation
                  : null,
              builder: (context) => ImportConfirmationDialog(
                preferences: controller.preferences.preferences,
                library: controller.library.library,
                incoming: backup,
              ),
            ) ??
            false;
      }
    } finally {
      if (confirmed) {
        await controller.applyImport(backup);
      } else {
        controller.declineImport();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final messages = context.messages;
    final palette = CareBridgePalette.of(context);
    final bodyStyle = TextStyle(color: palette.ink, fontSize: 18);
    return ListenableBuilder(
      listenable: Listenable.merge([controller, controller.library]),
      builder: (context, _) {
        final busy = controller.isBusy;
        final outcome = controller.outcome;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              container: true,
              header: true,
              child: Text(messages.backupTitle, style: textStyle),
            ),
            const SizedBox(height: 8),
            Text(messages.backupBody, style: bodyStyle),
            const SizedBox(height: 16),
            _BackupButton(
              key: const Key('backup-export'),
              icon: Icons.save_alt_rounded,
              label: messages.backupExport,
              textStyle: textStyle,
              onPressed: busy ? null : controller.export,
            ),
            const SizedBox(height: 12),
            _BackupButton(
              key: const Key('backup-import'),
              icon: Icons.restore_page_rounded,
              label: messages.backupImport,
              textStyle: textStyle,
              onPressed: busy ? null : () => _import(context),
            ),
            // Below both buttons, so a message never moves them.
            if (outcome != null)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: _BackupStatus(
                  outcome: outcome,
                  message: backupOutcomeMessage(
                    messages,
                    outcome,
                    problem: controller.problem,
                    leftOut: controller.leftOut,
                  ),
                ),
              ),
            if (controller.canUndoImport)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: CaregiverSmallButton(
                    key: const Key('backup-undo-import'),
                    icon: Icons.undo_rounded,
                    label: messages.backupUndoImport,
                    onPressed: controller.undoImport,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _BackupButton extends StatelessWidget {
  const _BackupButton({
    required this.icon,
    required this.label,
    required this.textStyle,
    required this.onPressed,
    super.key,
  });
  final IconData icon;
  final String label;
  final TextStyle textStyle;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = CareBridgePalette.of(context);
    return OutlinedButton.icon(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(72),
        alignment: AlignmentDirectional.centerStart,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        backgroundColor: palette.surface,
        foregroundColor: palette.ink,
        textStyle: textStyle,
        side: BorderSide(
          color: palette.outline,
          width: palette.isHighContrast ? 3 : 2,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      onPressed: onPressed,
      icon: Icon(icon, size: 36),
      label: Text(label),
    );
  }
}

class _BackupStatus extends StatelessWidget {
  const _BackupStatus({required this.outcome, required this.message});
  final BackupOutcome outcome;
  final String message;

  bool get _succeeded => switch (outcome) {
    BackupOutcome.exported ||
    BackupOutcome.imported ||
    BackupOutcome.importedWithoutChoices ||
    BackupOutcome.importUndone => true,
    _ => false,
  };

  bool get _cancelled =>
      outcome == BackupOutcome.exportCancelled ||
      outcome == BackupOutcome.importCancelled;

  @override
  Widget build(BuildContext context) {
    final palette = CareBridgePalette.of(context);
    final icon = _succeeded
        ? Icons.check_circle_rounded
        : _cancelled
        ? Icons.info_rounded
        : Icons.error_rounded;
    // Announced by screen readers when it appears or changes.
    return Semantics(
      key: const Key('backup-status'),
      container: true,
      liveRegion: true,
      label: message,
      child: ExcludeSemantics(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: palette.ink, size: 32),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: TextStyle(
                  color: palette.ink,
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Shows exactly what an import would change and asks before replacing.
class ImportConfirmationDialog extends StatelessWidget {
  const ImportConfirmationDialog({
    required this.preferences,
    required this.library,
    required this.incoming,
    super.key,
  });

  /// What is on the device now.
  final Preferences preferences;
  final BoardLibrary library;
  final Backup incoming;

  static String _onOff(AppLocalizations messages, bool value) =>
      value ? messages.stateOn : messages.stateOff;

  /// The choices on the first page, as the communicator sees them.
  static String _choicesSummary(AppLocalizations messages, Board board) {
    final shown = board.choices.where((choice) => choice.isVisible);
    final hidden = board.choices.length - shown.length;
    final labels = [
      for (final choice in shown) choice.labelIn(board.languages.shown),
    ];
    return '${labels.join(', ')}'
        '${hidden == 0 ? '' : ' ${messages.importHidden(hidden)}'}';
  }

  static String _boardsSummary(
    AppLocalizations messages,
    BoardLibrary library,
  ) => [
    for (final board in library.boards)
      messages.importBoard(board.name, board.everyChoice.length),
  ].join(', ');

  static int _count(Backup backup, MediaKind kind) =>
      backup.media.keys.where((ref) => ref.kind == kind).length;

  @override
  Widget build(BuildContext context) {
    final messages = context.messages;
    final palette = CareBridgePalette.of(context);
    final isTablet = MediaQuery.sizeOf(context).shortestSide >= 600;
    final titleStyle = TextStyle(
      color: palette.ink,
      fontSize: isTablet ? 28 : 24,
      fontWeight: FontWeight.w800,
    );
    final bodyStyle = TextStyle(color: palette.ink, fontSize: 20);
    final now = preferences.display;
    final after = incoming.preferencesOver(preferences).display;
    final hasOneBoard =
        library.boards.length == 1 && incoming.library?.boards.length == 1;
    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(20),
    );
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 2,
      child: AlertDialog(
        key: const Key('import-confirmation'),
        scrollable: true,
        backgroundColor: palette.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(
            color: palette.outline,
            width: palette.isHighContrast ? 3 : 2,
          ),
        ),
        title: Text(messages.importTitle, style: titleStyle),
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(messages.importBody, style: bodyStyle),
            const SizedBox(height: 16),
            Text(
              messages.importHighContrast(
                _onOff(messages, now.highContrast),
                _onOff(messages, after.highContrast),
              ),
              key: const Key('import-summary-high-contrast'),
              style: bodyStyle.copyWith(fontWeight: FontWeight.w800),
            ),
            if (incoming.hasAllPreferences) ...[
              const SizedBox(height: 8),
              Text(messages.importAllSettings, style: bodyStyle),
            ],
            const SizedBox(height: 16),
            if (incoming.library case final boards?) ...[
              Text(
                hasOneBoard
                    ? messages.importChoicesAfter(
                        _choicesSummary(messages, boards.active),
                      )
                    : messages.importBoardsAfter(
                        _boardsSummary(messages, boards),
                      ),
                key: const Key('import-summary-choices'),
                style: bodyStyle.copyWith(fontWeight: FontWeight.w800),
              ),
              if (incoming.media.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  messages.importMedia(
                    _count(incoming, MediaKind.photo),
                    _count(incoming, MediaKind.recording),
                  ),
                  key: const Key('import-summary-media'),
                  style: bodyStyle,
                ),
              ],
              const SizedBox(height: 8),
              Text(
                hasOneBoard
                    ? messages.importChoicesNow(
                        _choicesSummary(messages, library.active),
                      )
                    : messages.importBoardsNow(
                        _boardsSummary(messages, library),
                      ),
                style: bodyStyle,
              ),
            ] else
              Text(
                messages.importNoChoices,
                key: const Key('import-summary-choices'),
                style: bodyStyle,
              ),
            const SizedBox(height: 24),
            OutlinedButton(
              key: const Key('import-cancel'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(72),
                foregroundColor: palette.ink,
                backgroundColor: palette.surface,
                textStyle: titleStyle,
                side: BorderSide(color: palette.outline, width: 2),
                shape: buttonShape,
              ),
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(messages.importCancel),
            ),
            const SizedBox(height: 12),
            FilledButton(
              key: const Key('import-confirm'),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(72),
                backgroundColor: palette.selectedSurface,
                foregroundColor: palette.onSelectedSurface,
                textStyle: titleStyle,
                shape: buttonShape,
              ),
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(messages.importConfirm),
            ),
          ],
        ),
      ),
    );
  }
}
