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
class BackupSettingsSection extends StatefulWidget {
  const BackupSettingsSection({required this.controller, super.key});
  final BoardBackupController controller;

  @override
  State<BackupSettingsSection> createState() => _BackupSettingsSectionState();
}

class _BackupSettingsSectionState extends State<BackupSettingsSection> {
  BoardBackupController get controller => widget.controller;

  /// What was done, and the button that takes it back.
  final _result = GlobalKey();

  /// Waits for [work] and brings its result into view, which is often below
  /// the edge of the screen.
  Future<void> _showResultOf(Future<void> work) async {
    await work;
    await WidgetsBinding.instance.endOfFrame;
    // If it is taller than the screen, its start counts.
    for (final policy in [
      ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
      ScrollPositionAlignmentPolicy.keepVisibleAtStart,
    ]) {
      final result = _result.currentContext;
      if (result == null || !result.mounted) return;
      await Scrollable.ensureVisible(result, alignmentPolicy: policy);
    }
  }

  Future<void> _import() async {
    final backup = await controller.chooseImport();
    if (backup == null) return;
    var confirmed = false;
    try {
      if (mounted) {
        confirmed = await askCaregiver(
          context,
          (context) => ImportQuestion(
            preferences: controller.preferences.preferences,
            library: controller.library.library,
            incoming: backup,
          ),
        );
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
    return ListenableBuilder(
      listenable: Listenable.merge([controller, controller.library]),
      builder: (context, _) {
        final busy = controller.isBusy;
        final outcome = controller.outcome;
        return CaregiverSection(
          title: messages.backupTitle,
          help: messages.backupBody,
          children: [
            CaregiverButton(
              key: const Key('backup-export'),
              icon: Icons.save_alt_rounded,
              label: messages.backupExport,
              onPressed: busy ? null : () => _showResultOf(controller.export()),
            ),
            CaregiverButton(
              key: const Key('backup-import'),
              icon: Icons.restore_page_rounded,
              label: messages.backupImport,
              onPressed: busy ? null : () => _showResultOf(_import()),
            ),
            // Below both buttons, so a message never moves them.
            Padding(
              key: _result,
              padding: const EdgeInsets.only(top: 4, bottom: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 16,
                children: [
                  if (outcome != null)
                    _BackupStatus(
                      outcome: outcome,
                      message: backupOutcomeMessage(
                        messages,
                        outcome,
                        problem: controller.problem,
                        leftOut: controller.leftOut,
                      ),
                    ),
                  if (controller.canUndoImport)
                    CaregiverSmallButton(
                      key: const Key('backup-undo-import'),
                      icon: Icons.undo_rounded,
                      label: messages.backupUndoImport,
                      onPressed: busy
                          ? null
                          : () => _showResultOf(controller.undoImport()),
                    ),
                ],
              ),
            ),
          ],
        );
      },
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
class ImportQuestion extends StatelessWidget {
  const ImportQuestion({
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

  /// The choices on the main page, as the communicator sees them.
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
      messages.importBoard(messages.nameOf(board), board.everyChoice.length),
  ].join(', ');

  static int _count(Backup backup, MediaKind kind) =>
      backup.media.keys.where((ref) => ref.kind == kind).length;

  @override
  Widget build(BuildContext context) {
    final messages = context.messages;
    final now = preferences.display;
    final after = incoming.preferencesOver(preferences).display;
    final hasOneBoard =
        library.boards.length == 1 && incoming.library?.boards.length == 1;
    final hasBoards = incoming.library != null;
    return CaregiverQuestion(
      dialogKey: const Key('import-confirmation'),
      title: hasBoards ? messages.importBoardsTitle : messages.importTitle,
      cancelLabel: messages.importCancel,
      confirmLabel: messages.importConfirm,
      cancelKey: const Key('import-cancel'),
      confirmKey: const Key('import-confirm'),
      children: [
        CaregiverQuestionText(
          hasBoards ? messages.importBoardsBody : messages.importBody,
        ),
        const SizedBox(height: 16),
        // The one setting that changes how everything looks at once. Without
        // boards it is all there is in the backup.
        if (!hasBoards || now.highContrast != after.highContrast) ...[
          CaregiverQuestionText(
            messages.importHighContrast(
              _onOff(messages, now.highContrast),
              _onOff(messages, after.highContrast),
            ),
            key: const Key('import-summary-high-contrast'),
            isBold: true,
          ),
          const SizedBox(height: 16),
        ],
        if (incoming.library case final boards?) ...[
          CaregiverQuestionText(
            hasOneBoard
                ? messages.importChoicesAfter(
                    _choicesSummary(messages, boards.active),
                  )
                : messages.importBoardsAfter(_boardsSummary(messages, boards)),
            key: const Key('import-summary-choices'),
            isBold: true,
          ),
          if (incoming.media.isNotEmpty) ...[
            const SizedBox(height: 8),
            CaregiverQuestionText(
              messages.importMedia(
                _count(incoming, MediaKind.photo),
                _count(incoming, MediaKind.recording),
              ),
              key: const Key('import-summary-media'),
            ),
          ],
          const SizedBox(height: 8),
          CaregiverQuestionText(
            hasOneBoard
                ? messages.importChoicesNow(
                    _choicesSummary(messages, library.active),
                  )
                : messages.importBoardsNow(_boardsSummary(messages, library)),
          ),
        ] else
          CaregiverQuestionText(
            messages.importNoChoices,
            key: const Key('import-summary-choices'),
          ),
      ],
    );
  }
}
