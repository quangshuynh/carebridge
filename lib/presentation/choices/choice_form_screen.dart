import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../application/board_library_controller.dart';
import '../../application/care_bridge.dart';
import '../../domain/board/board.dart';
import '../../domain/board/board_choice.dart';
import '../../domain/board/board_language.dart';
import '../../domain/board/board_problem.dart';
import '../../domain/board/board_text.dart';
import '../../domain/choice_visual_catalog.dart';
import '../../domain/vocabulary/ready_made_choices.dart';
import '../care_bridge_theme.dart';
import '../messages.dart';
import '../widgets/communication_choice_card.dart';
import '../widgets/board_edit_status.dart';
import '../widgets/caregiver_widgets.dart';

/// The words typed for one language.
class _WordsFields {
  _WordsFields(this.language, this.saved)
    : label = TextEditingController(text: saved?.label ?? ''),
      phrase = TextEditingController(text: saved?.phrase ?? '');
  final BoardLanguage language;
  final ChoiceWords? saved;
  final TextEditingController label;
  final TextEditingController phrase;
  BoardProblem? labelProblem;
  BoardProblem? phraseProblem;

  String get typedLabel => BoardText.normalize(label.text);
  String get typedPhrase => BoardText.normalize(phrase.text);

  /// Nothing is typed, so the choice has no words in this language.
  bool get isBlank => typedLabel.isEmpty && typedPhrase.isEmpty;

  bool get hasChanges =>
      typedLabel != (saved?.label ?? '') ||
      typedPhrase != (saved?.phrase ?? '');

  bool get hasProblem => labelProblem != null || phraseProblem != null;

  void check() {
    labelProblem = BoardText.labelProblem(typedLabel);
    phraseProblem = BoardText.phraseProblem(typedPhrase);
  }

  void clearProblems() => labelProblem = phraseProblem = null;

  /// A recording stays only while it still says what is written.
  ChoiceWords get words => ChoiceWords(
    label: typedLabel,
    phrase: typedPhrase,
    recording: typedPhrase == saved?.phrase ? saved?.recording : null,
  );

  void dispose() {
    label.dispose();
    phrase.dispose();
  }
}

/// Adds a choice, or changes [editing]'s words and picture. Nothing is
/// saved until Save; leaving with unsaved changes asks first.
class ChoiceFormScreen extends StatefulWidget {
  const ChoiceFormScreen({
    required this.app,
    required this.boardId,
    required this.place,
    this.editing,
    super.key,
  });
  final CareBridge app;
  final String boardId;

  /// Where a new choice is added.
  final BoardPlace place;

  /// The choice being changed; null adds a new one.
  final BoardChoice? editing;

  @override
  State<ChoiceFormScreen> createState() => _ChoiceFormScreenState();
}

class _ChoiceFormScreenState extends State<ChoiceFormScreen> {
  late final BoardLanguages _languages =
      (widget.app.library.library.byId(widget.boardId) ??
              widget.app.library.active)
          .languages;
  late final List<_WordsFields> _fields = [
    for (final language in _languages.used)
      _WordsFields(language, widget.editing?.words[language]),
  ];
  // A new choice has no picture until the caregiver picks one: CareBridge
  // never guesses what a choice should look like.
  late ChoicePicture? _picture = widget.editing?.picture;
  late String _colorId =
      widget.editing?.colorId ?? ChoiceVisualCatalog.colors.first.id;

  bool _isPictureMissing = false;
  String? _saveError;
  bool _isSaving = false;
  bool _isDone = false;

  // A line break or tab, typed or pasted, becomes a space so words on
  // either side never run together.
  static final _noLineBreaks = FilteringTextInputFormatter.deny(
    RegExp(r'[\r\n\t]'),
    replacementString: ' ',
  );

  bool get _hasChanges =>
      _fields.any((fields) => fields.hasChanges) ||
      _picture != widget.editing?.picture ||
      _colorId !=
          (widget.editing?.colorId ?? ChoiceVisualCatalog.colors.first.id);

  @override
  void initState() {
    super.initState();
    // Rebuilds the preview as the caregiver types.
    for (final fields in _fields) {
      fields.label.addListener(_refresh);
      fields.phrase.addListener(_refresh);
    }
  }

  void _refresh() => setState(() {});

  @override
  void dispose() {
    for (final fields in _fields) {
      fields.dispose();
    }
    super.dispose();
  }

  String? _textError(BoardProblem? problem) => switch (problem) {
    null => null,
    BoardProblem.blankLabel => context.messages.formBlankLabel,
    BoardProblem.labelTooLong => context.messages.formTooLong(
      BoardLimits.maxLabelLength,
    ),
    BoardProblem.blankPhrase => context.messages.formBlankPhrase,
    BoardProblem.phraseTooLong => context.messages.formTooLong(
      BoardLimits.maxPhraseLength,
    ),
    _ => context.messages.formInvalidText,
  };

  /// Marks what is missing. A language may be left out altogether as long as
  /// the choice has words in another.
  bool _check() {
    final filled = _fields.where((fields) => !fields.isBlank);
    for (final fields in _fields) {
      fields.clearProblems();
    }
    for (final fields in filled.isEmpty ? _fields.take(1) : filled) {
      fields.check();
    }
    _isPictureMissing = _picture == null;
    return !_isPictureMissing && !_fields.any((fields) => fields.hasProblem);
  }

  Future<void> _save() async {
    if (_isSaving || _isDone) return;
    final isComplete = _check();
    setState(() => _saveError = null);
    if (!isComplete) return;
    final typed = {
      for (final fields in _fields)
        if (!fields.isBlank) fields.language: fields.words,
    };
    final editing = widget.editing;
    final draft = ChoiceDraft(
      words: editing == null
          ? typed
          : {
              for (final MapEntry(key: language, value: words)
                  in ReadyMadeChoices.reworded(editing, typed).entries)
                // A language emptied on purpose is left out.
                if (typed.containsKey(language) ||
                    !_languages.used.contains(language))
                  language: words,
            },
      picture: _picture!,
      colorId: _colorId,
    );
    setState(() => _isSaving = true);
    final result = await widget.app.library.edit(
      widget.boardId,
      (board) => editing == null
          ? board.withAdded(widget.place, draft)
          : board.withEdited(editing.id, draft),
    );
    if (!mounted) return;
    setState(() {
      _isSaving = false;
      switch (result.outcome) {
        case BoardEditOutcome.saved:
          _isDone = true;
        case BoardEditOutcome.ignored:
          _saveError = context.messages.formStillSaving;
        case BoardEditOutcome.rejected || BoardEditOutcome.saveFailed:
          _saveError = boardEditMessage(context.messages, result);
      }
    });
    if (_isDone) Navigator.of(context).pop();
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
    if (!discard || !mounted) return;
    _isDone = true;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final messages = context.messages;
    final title = caregiverTitleStyle(context);
    final body = caregiverBodyStyle(context);
    final adding = widget.editing == null;
    final missing =
        _isPictureMissing || _fields.any((fields) => fields.hasProblem);
    final status = _saveError ?? (missing ? messages.formAttention : null);
    return PopScope(
      canPop: _isDone || !_hasChanges,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmLeave();
      },
      child: CaregiverScaffold(
        title: adding ? messages.formNewTitle : messages.formEditTitle,
        listKey: const Key('choice-form-list'),
        status: status == null
            ? null
            : CaregiverStatus(
                key: const Key('choice-save-error'),
                message: status,
                isProblem: true,
              ),
        children: [
          Center(
            child: _Preview(
              words: {
                for (final fields in _fields)
                  if (fields.typedLabel.isNotEmpty)
                    fields.language: ChoiceWords(
                      label: fields.typedLabel,
                      phrase: fields.typedPhrase,
                    ),
              },
              languages: _languages,
              picture: _picture,
              colorId: _colorId,
            ),
          ),
          for (final fields in _fields) ...[
            const SizedBox(height: 24),
            ..._wordsFields(fields),
          ],
          const SizedBox(height: 24),
          Semantics(
            header: true,
            child: Text(messages.formPicture, style: title),
          ),
          if (_isPictureMissing)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                messages.formNoPicture,
                key: const Key('choice-icon-error'),
                style: body.copyWith(fontWeight: FontWeight.w800),
              ),
            ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final option in ChoiceVisualCatalog.icons)
                _IconOptionButton(
                  option: option,
                  selected: _picture == IconPicture(option.id),
                  onSelect: () => setState(() {
                    _picture = IconPicture(option.id);
                    _isPictureMissing = false;
                  }),
                ),
            ],
          ),
          const SizedBox(height: 24),
          Semantics(
            header: true,
            child: Text(messages.formColor, style: title),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final option in ChoiceVisualCatalog.colors)
                _ColorOptionButton(
                  option: option,
                  selected: option.id == _colorId,
                  onSelect: () => setState(() => _colorId = option.id),
                ),
            ],
          ),
          const SizedBox(height: 32),
          CaregiverButton(
            key: const Key('choice-save'),
            icon: Icons.check_rounded,
            label: adding ? messages.formAdd : messages.formSave,
            filled: true,
            onPressed: _isSaving ? null : _save,
          ),
          const SizedBox(height: 12),
          CaregiverButton(
            key: const Key('choice-cancel'),
            icon: Icons.close_rounded,
            label: messages.cancel,
            onPressed: () => Navigator.of(context).maybePop(),
          ),
        ],
      ),
    );
  }

  /// The label and phrase in one language, under its name when the board
  /// uses more than one.
  List<Widget> _wordsFields(_WordsFields fields) {
    final messages = context.messages;
    final body = caregiverBodyStyle(context);
    final fieldStyle = TextStyle(
      color: CareBridgePalette.of(context).ink,
      fontSize: 22,
      locale: fields.language.locale,
    );
    final isOnly = _fields.length == 1;
    // The original English fields keep their names.
    final suffix = fields.language == BoardLanguage.english
        ? ''
        : '-${fields.language.code}';
    InputDecoration decoration({
      required String label,
      required BoardProblem? problem,
      String? help,
    }) => InputDecoration(
      labelText: isOnly ? label : '$label (${fields.language.ownName})',
      labelStyle: body,
      helperText: help,
      helperStyle: body,
      errorText: _textError(problem),
      errorStyle: body.copyWith(fontWeight: FontWeight.w700),
      border: const OutlineInputBorder(),
    );
    return [
      if (!isOnly) ...[
        Semantics(
          header: true,
          child: Text(
            fields.language.ownName,
            style: caregiverTitleStyle(context),
          ),
        ),
        const SizedBox(height: 16),
      ],
      TextField(
        key: Key('choice-label-field$suffix'),
        controller: fields.label,
        style: fieldStyle,
        maxLength: BoardLimits.maxLabelLength,
        inputFormatters: [_noLineBreaks],
        textCapitalization: TextCapitalization.sentences,
        textInputAction: TextInputAction.next,
        hintLocales: [fields.language.locale],
        decoration: decoration(
          label: messages.formLabel,
          problem: fields.labelProblem,
        ),
      ),
      const SizedBox(height: 16),
      TextField(
        key: Key('choice-phrase-field$suffix'),
        controller: fields.phrase,
        style: fieldStyle,
        minLines: 2,
        maxLines: 4,
        maxLength: BoardLimits.maxPhraseLength,
        keyboardType: TextInputType.text,
        inputFormatters: [_noLineBreaks],
        textCapitalization: TextCapitalization.sentences,
        textInputAction: TextInputAction.done,
        hintLocales: [fields.language.locale],
        decoration: decoration(
          label: messages.formPhrase,
          problem: fields.phraseProblem,
          help: messages.formPhraseHelp,
        ),
      ),
    ];
  }
}

/// The button as it will look on the board, at a fixed size.
class _Preview extends StatelessWidget {
  const _Preview({
    required this.words,
    required this.languages,
    required this.picture,
    required this.colorId,
  });
  final Map<BoardLanguage, ChoiceWords> words;
  final BoardLanguages languages;
  final ChoicePicture? picture;
  final String colorId;

  static const size = 160.0;
  static const _noWords = ChoiceWords(label: '', phrase: '');

  @override
  Widget build(BuildContext context) {
    final Widget preview;
    if (picture case final picture?) {
      preview = CommunicationChoiceCard(
        choice: BoardChoice(
          id: 'preview',
          words: words.isEmpty ? {languages.shown.first: _noWords} : words,
          picture: picture,
          colorId: colorId,
        ),
        languages: languages.shown,
        isSelected: false,
        onActivate: () {},
      );
    } else {
      final palette = CareBridgePalette.of(context);
      preview = DecoratedBox(
        decoration: BoxDecoration(
          color: ChoiceVisualCatalog.colorById(colorId)!.color,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: palette.idleBorder, width: 2),
        ),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Text(
              context.messages.formPreviewEmpty,
              textAlign: TextAlign.center,
              style: caregiverBodyStyle(context),
            ),
          ),
        ),
      );
    }
    return SizedBox.square(
      key: const Key('choice-form-preview'),
      dimension: size,
      child: ExcludeSemantics(child: IgnorePointer(child: preview)),
    );
  }
}

class _IconOptionButton extends StatelessWidget {
  const _IconOptionButton({
    required this.option,
    required this.selected,
    required this.onSelect,
  });
  final ChoiceIconOption option;
  final bool selected;
  final VoidCallback onSelect;

  static const size = 72.0;

  @override
  Widget build(BuildContext context) {
    final palette = CareBridgePalette.of(context);
    return Semantics(
      button: true,
      inMutuallyExclusiveGroup: true,
      selected: selected,
      label: option.nameIn(context.menuLanguage),
      onTap: onSelect,
      excludeSemantics: true,
      child: Material(
        color: selected ? palette.selectedSurface : palette.surface,
        animationDuration: Duration.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: selected || palette.isHighContrast
                ? palette.outline
                : palette.idleBorder,
            width: selected ? 4 : palette.idleBorderWidth,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: Key('choice-icon-${option.id}'),
          onTap: onSelect,
          child: SizedBox.square(
            dimension: size,
            child: Icon(
              option.icon,
              size: size * 0.6,
              color: selected ? palette.onSelectedSurface : palette.ink,
            ),
          ),
        ),
      ),
    );
  }
}

class _ColorOptionButton extends StatelessWidget {
  const _ColorOptionButton({
    required this.option,
    required this.selected,
    required this.onSelect,
  });
  final ChoiceColorOption option;
  final bool selected;
  final VoidCallback onSelect;

  @override
  Widget build(BuildContext context) {
    final palette = CareBridgePalette.of(context);
    return Semantics(
      button: true,
      inMutuallyExclusiveGroup: true,
      selected: selected,
      label: option.nameIn(context.menuLanguage),
      onTap: onSelect,
      excludeSemantics: true,
      child: Material(
        color: palette.surface,
        animationDuration: Duration.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: selected || palette.isHighContrast
                ? palette.outline
                : palette.idleBorder,
            width: selected ? 4 : palette.idleBorderWidth,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: Key('choice-color-${option.id}'),
          onTap: onSelect,
          child: SizedBox(
            width: 96,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: option.color,
                      shape: BoxShape.circle,
                      border: Border.all(color: palette.outline, width: 2),
                    ),
                    // The selected color is marked by more than its border.
                    child: selected
                        ? Icon(
                            Icons.check_rounded,
                            color: palette.outline,
                            size: 32,
                          )
                        : null,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    option.nameIn(context.menuLanguage),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: palette.ink,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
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
