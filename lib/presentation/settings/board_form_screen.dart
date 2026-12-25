import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../application/board_library_controller.dart';
import '../../application/care_bridge.dart';
import '../../domain/board/board.dart';
import '../../domain/board/board_problem.dart';
import '../../domain/board/board_text.dart';
import '../../domain/vocabulary/ready_made_boards.dart';
import '../../l10n/app_localizations.dart';
import '../care_bridge_theme.dart';
import '../caregiver_route.dart';
import '../messages.dart';
import '../widgets/board_edit_status.dart';
import '../widgets/caregiver_widgets.dart';
import '../widgets/named_field.dart';
import 'board_summary.dart';

/// Adds a board from a starting point, or renames one. Nothing is saved
/// until the button at the end; leaving with unsaved changes asks first.
/// Closes with what it did, for the page below to say.
class BoardFormScreen extends StatefulWidget {
  const BoardFormScreen({required this.app, this.renaming, super.key});
  final CareBridge app;

  /// The board being renamed; null adds a new one.
  final Board? renaming;

  @override
  State<BoardFormScreen> createState() => _BoardFormScreenState();
}

class _BoardFormScreenState extends State<BoardFormScreen> {
  /// The boards to start from, in the languages of the board in use.
  late final Map<ReadyMadeBoard, Board> _starts = {
    for (final start in ReadyMadeBoard.values)
      start: ReadyMadeBoards.build(
        start,
        name: _startName(context.messages, start),
        languages: widget.app.library.active.languages,
        self: widget.app.library.active.vietnameseSelf,
      ),
  };
  ReadyMadeBoard _start = ReadyMadeBoard.original;
  late final _name = TextEditingController(text: _givenName);
  BoardProblem? _problem;
  String? _saveError;
  bool _isSaving = false;

  /// The name in the field until the caregiver types another.
  String get _givenName => switch (widget.renaming) {
    null => widget.app.library.library.availableName(_starts[_start]!.name),
    final board => context.messages.nameOf(board),
  };

  String get _typedName => BoardText.normalize(_name.text);

  bool get _hasChanges =>
      _start != ReadyMadeBoard.original || _typedName != _givenName;

  // A line break or tab, typed or pasted, becomes a space so words on
  // either side never run together.
  static final _noLineBreaks = FilteringTextInputFormatter.deny(
    RegExp(r'[\r\n\t]'),
    replacementString: ' ',
  );

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _startFrom(ReadyMadeBoard start) => setState(() {
    final hasOwnName = _typedName.isNotEmpty && _typedName != _givenName;
    _start = start;
    if (!hasOwnName) _name.text = _givenName;
  });

  Future<void> _save() async {
    if (_isSaving) return;
    closeKeyboard();
    final name = _typedName;
    final problem = BoardText.boardNameProblem(name);
    setState(() {
      _problem = problem;
      _saveError = null;
      _isSaving = problem == null;
    });
    if (problem != null) return;
    final messages = context.messages;
    final library = widget.app.library;
    final (result, done) = switch (widget.renaming) {
      null => (
        await library.change(
          (library) => library.withAdded(_starts[_start]!.withName(name)),
        ),
        messages.boardAdded(name),
      ),
      final board => (
        await library.edit(
          board.id,
          (board) => name == _givenName ? board : board.withName(name),
        ),
        messages.boardRenamed(name),
      ),
    };
    if (!mounted) return;
    if (result.isSaved) return closePage(context, done);
    setState(() {
      _isSaving = false;
      _saveError = result.outcome == BoardEditOutcome.ignored
          ? messages.formStillSaving
          : boardEditMessage(messages, result);
    });
  }

  Future<void> _confirmLeave() async {
    final messages = context.messages;
    final discard = await confirmCaregiverAction(
      context,
      dialogKey: const Key('discard-confirmation'),
      title: messages.discardTitle,
      message: messages.discardBody,
      cancelLabel: messages.discardCancel,
      confirmLabel: messages.discardConfirm,
      cancelKey: const Key('discard-cancel'),
      confirmKey: const Key('discard-confirm'),
    );
    if (discard && mounted) closePage<void>(context);
  }

  @override
  Widget build(BuildContext context) {
    final messages = context.messages;
    final body = caregiverBodyStyle(context);
    final isAdding = widget.renaming == null;
    final status =
        _saveError ?? (_problem == null ? null : messages.formAttention);
    return PopScope(
      canPop: !_hasChanges,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmLeave();
      },
      child: CaregiverScaffold(
        title: isAdding ? messages.boardNewTitle : messages.boardRename,
        listKey: const Key('board-form-list'),
        status: status == null
            ? null
            : CaregiverStatus(
                key: const Key('board-form-status'),
                message: status,
                isProblem: true,
              ),
        children: [
          if (isAdding) ...[
            CaregiverSection(
              title: messages.boardStartFrom,
              children: [
                CaregiverOptions(
                  name: 'board-start',
                  options: [
                    for (final MapEntry(key: start, value: board)
                        in _starts.entries)
                      CaregiverOption(
                        start,
                        board.name,
                        help: _startHelp(messages, start),
                        id: start.name,
                        pictures: BoardPictures(board),
                      ),
                  ],
                  selected: _start,
                  onSelect: _startFrom,
                ),
              ],
            ),
            const SizedBox(height: 32),
          ],
          NamedField(
            name: messages.boardName,
            length: (
              typed: BoardText.length(_name.text),
              most: BoardLimits.maxBoardNameLength,
            ),
            help: messages.boardNameHelp,
            problem: switch (_problem) {
              null => null,
              BoardProblem.blankName => messages.boardNameBlank,
              BoardProblem.nameTooLong => messages.formTooLong(
                BoardLimits.maxBoardNameLength,
              ),
              _ => messages.formInvalidText,
            },
            usualProblem: messages.boardNameBlank,
            field: TextField(
              key: const Key('board-name-field'),
              controller: _name,
              onChanged: (_) => setState(() => _problem = null),
              style: TextStyle(
                color: CareBridgePalette.of(context).ink,
                fontSize: 22,
              ),
              maxLength: BoardLimits.maxBoardNameLength,
              inputFormatters: [_noLineBreaks],
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.done,
              decoration: formFieldDecoration(
                context,
                hasProblem: _problem != null,
              ),
            ),
          ),
          if (isAdding) ...[
            const SizedBox(height: 16),
            Text(messages.boardNewNote, style: body),
          ],
          const SizedBox(height: 24),
          CaregiverButton(
            key: const Key('board-save'),
            icon: Icons.check_rounded,
            label: isAdding ? messages.boardAddThis : messages.formSave,
            filled: true,
            onPressed: _isSaving ? null : _save,
          ),
          const SizedBox(height: 12),
          CaregiverButton(
            key: const Key('board-cancel'),
            icon: Icons.close_rounded,
            label: messages.cancel,
            onPressed: () => Navigator.of(context).maybePop(),
          ),
        ],
      ),
    );
  }
}

String _startName(AppLocalizations messages, ReadyMadeBoard start) =>
    switch (start) {
      ReadyMadeBoard.original => messages.boardStartOriginal,
      ReadyMadeBoard.everyday => messages.boardStartEveryday,
      ReadyMadeBoard.fourChoices => messages.boardStartFour,
      ReadyMadeBoard.yesAndNo => messages.boardStartYesNo,
      ReadyMadeBoard.empty => messages.boardStartEmpty,
    };

String _startHelp(AppLocalizations messages, ReadyMadeBoard start) =>
    switch (start) {
      ReadyMadeBoard.original => messages.boardStartOriginalHelp,
      ReadyMadeBoard.everyday => messages.boardStartEverydayHelp,
      ReadyMadeBoard.fourChoices => messages.boardStartFourHelp,
      ReadyMadeBoard.yesAndNo => messages.boardStartYesNoHelp,
      ReadyMadeBoard.empty => messages.boardStartEmptyHelp,
    };
