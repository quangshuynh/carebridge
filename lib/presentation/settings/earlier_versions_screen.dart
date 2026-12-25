import 'package:material_ui/material_ui.dart';

import '../../application/care_bridge.dart';
import '../../domain/board/board_library.dart';
import '../../l10n/app_localizations.dart';
import '../../services/board_library_store.dart';
import '../caregiver_route.dart';
import '../messages.dart';
import '../widgets/board_edit_status.dart';
import '../widgets/caregiver_widgets.dart';
import '../widgets/fitted_text.dart';
import 'board_summary.dart';

String _timeOf(BuildContext context, DateTime time) =>
    MaterialLocalizations.of(context).formatTimeOfDay(
      TimeOfDay.fromDateTime(time),
      alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
    );

String _reasonText(AppLocalizations messages, VersionReason reason) =>
    switch (reason) {
      VersionReason.changes => messages.versionReasonChanges,
      VersionReason.import => messages.versionReasonImport,
      VersionReason.restore => messages.versionReasonRestore,
      VersionReason.reset => messages.versionReasonReset,
    };

/// The boards as they were earlier, newest first. Each opens a page that
/// says what would come back.
class EarlierVersionsScreen extends StatefulWidget {
  const EarlierVersionsScreen({required this.app, super.key});
  final CareBridge app;

  @override
  State<EarlierVersionsScreen> createState() => _EarlierVersionsScreenState();
}

class _EarlierVersionsScreenState extends State<EarlierVersionsScreen> {
  /// Null while they are read for the first time, or when that failed.
  List<LibraryVersion>? _versions;
  bool _hasFailed = false;

  @override
  void initState() {
    super.initState();
    _read();
  }

  Future<void> _read() async {
    List<LibraryVersion>? versions;
    try {
      versions = await widget.app.library.versions();
    } catch (_) {
      // Said on the page, with a way to try again.
    }
    if (!mounted) return;
    setState(() {
      _versions = versions;
      _hasFailed = versions == null;
    });
  }

  void _tryAgain() {
    setState(() => _hasFailed = false);
    _read();
  }

  Future<void> _open(LibraryVersion version) async {
    await openBoardPage(
      context,
      widget.app.library,
      (context) => EarlierVersionScreen(app: widget.app, version: version),
    );
    // Bringing one back keeps another.
    if (mounted) await _read();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.app.library,
    builder: (context, _) {
      final messages = context.messages;
      final body = caregiverBodyStyle(context);
      final versions = _versions;
      return CaregiverScaffold(
        title: messages.versionListTitle,
        listKey: const Key('versions-list'),
        status: boardEditStatus(
          context,
          widget.app.library,
          key: const Key('versions-status'),
        ),
        children: [
          CaregiverButton(
            key: const Key('versions-back-to-board'),
            icon: Icons.arrow_back_rounded,
            label: messages.backToBoard,
            filled: true,
            onPressed: () => goBackToBoard(context),
          ),
          const SizedBox(height: 16),
          Text(
            messages.versionIntro(BoardLibraryStore.maxVersions),
            style: body,
          ),
          if (_hasFailed) ...[
            const SizedBox(height: 24),
            CaregiverStatus(
              key: const Key('versions-failed'),
              message: messages.versionReadFailed,
              isProblem: true,
            ),
            const SizedBox(height: 16),
            CaregiverButton(
              key: const Key('versions-try-again'),
              icon: Icons.refresh_rounded,
              label: messages.versionTryAgain,
              onPressed: _tryAgain,
            ),
          ] else if (versions == null || versions.isEmpty) ...[
            const SizedBox(height: 24),
            Text(
              versions == null ? messages.versionReading : messages.versionNone,
              key: Key(versions == null ? 'versions-reading' : 'versions-none'),
              style: body.copyWith(fontWeight: FontWeight.w800),
            ),
          ] else
            for (final MapEntry(key: day, value: versions) in _byDay(
              versions,
            ).entries) ...[
              const SizedBox(height: 32),
              CaregiverSection(
                title: MaterialLocalizations.of(context).formatFullDate(day),
                children: [
                  for (final version in versions)
                    _VersionRow(
                      key: Key('versions-row-${version.id}'),
                      version: version,
                      onOpen: () => _open(version),
                    ),
                ],
              ),
            ],
        ],
      );
    },
  );

  /// The versions of each day, keeping their order.
  static Map<DateTime, List<LibraryVersion>> _byDay(
    List<LibraryVersion> versions,
  ) {
    final days = <DateTime, List<LibraryVersion>>{};
    for (final version in versions) {
      final day = DateUtils.dateOnly(version.savedAt.toLocal());
      (days[day] ??= []).add(version);
    }
    return days;
  }
}

class _VersionRow extends StatelessWidget {
  const _VersionRow({required this.version, required this.onOpen, super.key});
  final LibraryVersion version;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final messages = context.messages;
    final body = caregiverBodyStyle(context);
    final time = _timeOf(context, version.savedAt.toLocal());
    final reason = _reasonText(messages, version.reason);
    final boards = boardsText(messages, version.library);
    return OpenRow(
      label: [time, reason, boards].join('. '),
      onOpen: onOpen,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(time, style: caregiverTitleStyle(context)),
          Text(reason, style: body.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          FittedText(
            boards,
            style: body,
            maxLines: 100,
            minFontSize: 18,
            textAlign: TextAlign.start,
          ),
        ],
      ),
    );
  }
}

/// What bringing one version back would change, and the button that does it.
/// Closes with what it did, for the list to say.
class EarlierVersionScreen extends StatelessWidget {
  const EarlierVersionScreen({
    required this.app,
    required this.version,
    super.key,
  });
  final CareBridge app;
  final LibraryVersion version;

  Future<void> _bringBack(BuildContext context) async {
    final messages = context.messages;
    final confirmed = await confirmCaregiverAction(
      context,
      dialogKey: const Key('version-confirmation'),
      title: messages.versionConfirmTitle,
      message: messages.versionConfirmBody,
      cancelLabel: messages.resetCancel,
      confirmLabel: messages.versionConfirm,
      cancelKey: const Key('version-cancel'),
      confirmKey: const Key('version-confirm'),
    );
    if (!confirmed) return;
    final result = await app.library.restore(version);
    if (result.isSaved && context.mounted) {
      closePage(context, messages.editRestored);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: app.library,
    builder: (context, _) {
      final messages = context.messages;
      final body = caregiverBodyStyle(context);
      final savedAt = version.savedAt.toLocal();
      final isSame = version.library == app.library.library;
      return CaregiverScaffold(
        title: messages.versionTitle,
        listKey: const Key('version-list'),
        status: boardEditStatus(
          context,
          app.library,
          key: const Key('version-status'),
        ),
        children: [
          Text(
            messages.versionTime(
              MaterialLocalizations.of(context).formatFullDate(savedAt),
              _timeOf(context, savedAt),
            ),
            key: const Key('version-time'),
            style: caregiverTitleStyle(context),
          ),
          const SizedBox(height: 8),
          Text(_reasonText(messages, version.reason), style: body),
          const SizedBox(height: 32),
          _Boards(
            key: const Key('version-comes-back'),
            title: messages.versionComesBack,
            library: version.library,
          ),
          const SizedBox(height: 32),
          _Boards(
            key: const Key('version-replaces'),
            title: messages.versionReplaces,
            library: app.library.library,
          ),
          const SizedBox(height: 32),
          Text(
            isSame ? messages.versionSame : messages.versionOnlyBoards,
            style: body,
          ),
          const SizedBox(height: 16),
          CaregiverButton(
            key: const Key('version-bring-back'),
            icon: Icons.settings_backup_restore_rounded,
            label: messages.versionBringBack,
            filled: true,
            onPressed: isSame ? null : () => _bringBack(context),
          ),
        ],
      );
    },
  );
}

class _Boards extends StatelessWidget {
  const _Boards({required this.title, required this.library, super.key});
  final String title;
  final BoardLibrary library;

  @override
  Widget build(BuildContext context) => CaregiverSection(
    title: title,
    children: [
      for (final board in library.boards)
        BoardSummary(board: board, isInUse: board.id == library.activeId),
    ],
  );
}
