import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../application/board_library_controller.dart';
import '../../application/care_bridge.dart';
import '../../domain/board/board.dart';
import '../../domain/board/board_language.dart';
import '../../domain/board/vietnamese_self.dart';
import '../../domain/preferences/preferences.dart';
import '../../domain/vocabulary/ready_made_choices.dart';
import '../../l10n/app_localizations.dart';
import '../caregiver_route.dart';
import '../messages.dart';
import '../widgets/board_edit_status.dart';
import '../widgets/caregiver_widgets.dart';
import '../widgets/missing_page.dart';
import '../widgets/preferences_status.dart';
import 'voice_screen.dart';

/// The language settings are read in, and everything about the languages of
/// one board: which it shows and says, words it still lacks, the word for
/// "I", and the voices.
class LanguagesScreen extends StatefulWidget {
  const LanguagesScreen({required this.app, required this.boardId, super.key});
  final CareBridge app;
  final String boardId;

  @override
  State<LanguagesScreen> createState() => _LanguagesScreenState();
}

class _LanguagesScreenState extends State<LanguagesScreen> {
  /// How many choices got words on this visit. The button that added them
  /// then stays, off, so nothing else comes under the finger that pressed it.
  int _added = 0;

  CareBridge get _app => widget.app;
  BoardLibraryController get _library => widget.app.library;

  void _edit(Board Function(Board board) change) =>
      _library.edit(widget.boardId, change);

  Future<void> _addWords(int count) async {
    final result = await _library.edit(
      widget.boardId,
      ReadyMadeChoices.withSuggestions,
    );
    if (result.isSaved && mounted) setState(() => _added = count);
  }

  void _openVoice(BoardLanguage language) {
    _library.clearResult();
    Navigator.of(context).push(
      caregiverRoute<void>(
        context,
        (context) => VoiceScreen(app: _app, language: language),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([_app.preferences, _library]),
    builder: (context, _) {
      final messages = context.messages;
      final board = _library.library.byId(widget.boardId);
      // Undoing may take the board itself away.
      if (board == null) {
        return MissingPage(
          library: _library,
          name: 'languages',
          title: messages.languageTitle,
          message: messages.boardGone,
        );
      }
      return CaregiverScaffold(
        title: messages.languageTitle,
        listKey: const Key('languages-list'),
        status: BoardEditBar(
          library: _library,
          messageKey: const Key('languages-status'),
          otherwise: preferencesStatus(context, _app.preferences),
        ),
        children: [
          CaregiverSection(
            title: messages.languageSettings,
            help: messages.languageSettingsHelp,
            children: [
              CaregiverOptions(
                name: 'menu-language',
                options: [
                  for (final option in MenuLanguage.values)
                    CaregiverOption(
                      option,
                      option.language?.ownName ?? messages.languageDevice,
                    ),
                ],
                selected: _app.preferences.preferences.menuLanguage,
                onSelect: (option) {
                  // Not about the boards, as the last message still may be.
                  _library.clearResult();
                  _app.preferences.update(
                    (preferences) => preferences.copyWith(menuLanguage: option),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 48),
          ..._boardSections(messages, board),
        ],
      );
    },
  );

  List<Widget> _boardSections(AppLocalizations messages, Board board) {
    // Named only when it could be mistaken for another one.
    final isOnly = _library.library.boards.length == 1;
    // Options stay on while a change saves; one made meanwhile is ignored.
    final edit = _library.isLoaded ? _edit : null;
    final lacking = ReadyMadeChoices.lackingWords(board).length;
    final known = ReadyMadeChoices.suggestionsFor(board).length;
    return [
      _LanguageOrderSection(
        name: 'shown',
        title: isOnly
            ? messages.languageShown
            : messages.languageShownOn(messages.nameOf(board)),
        help: messages.languageShownHelp,
        languages: board.languages.shown,
        onSelect: edit == null
            ? null
            : (languages) => edit(
                (board) => board.withLanguages(
                  board.languages.copyWith(shown: languages),
                ),
              ),
      ),
      const SizedBox(height: 32),
      _LanguageOrderSection(
        name: 'said',
        title: isOnly
            ? messages.languageSaid
            : messages.languageSaidOn(messages.nameOf(board)),
        help: messages.languageSaidHelp,
        languages: board.languages.spoken,
        onSelect: edit == null
            ? null
            : (languages) => edit(
                (board) => board.withLanguages(
                  board.languages.copyWith(spoken: languages),
                ),
              ),
      ),
      if (lacking > 0 || _added > 0) ...[
        const SizedBox(height: 32),
        _MissingWordsSection(
          known: known,
          unknown: lacking - known,
          added: _added,
          onAdd: edit == null ? null : _addWords,
        ),
      ],
      if (board.languages.used.contains(BoardLanguage.vietnamese)) ...[
        const SizedBox(height: 48),
        CaregiverSection(
          title: messages.languageSelf,
          help: messages.languageSelfHelp,
          children: [
            CaregiverOptions<VietnameseSelf>(
              name: 'vietnamese-self',
              options: [
                for (final self in VietnameseSelf.values)
                  CaregiverOption(
                    self,
                    self == VietnameseSelf.omitted
                        ? messages.languageSelfNone
                        : self.fill('{self}'),
                    id: self.id,
                    help: ReadyMadeChoices.byId('rest')
                        .wordsIn(BoardLanguage.vietnamese, self)
                        .phrase,
                  ),
              ],
              selected: board.vietnameseSelf,
              onSelect: edit == null
                  ? null
                  : (self) => edit(
                      (board) =>
                          ReadyMadeChoices.withVietnameseSelf(board, self),
                    ),
            ),
          ],
        ),
      ],
      const SizedBox(height: 48),
      CaregiverSection(
        title: messages.voiceSection,
        children: [
          for (final language in board.languages.spoken)
            VoiceLink(
              key: ValueKey(language),
              app: _app,
              language: language,
              onPressed: () => _openVoice(language),
            ),
        ],
      ),
    ];
  }
}

/// The ways to use one or both languages, in order.
enum _LanguageOrder {
  english('en', [BoardLanguage.english]),
  vietnamese('vi', [BoardLanguage.vietnamese]),
  englishFirst('en-vi', [BoardLanguage.english, BoardLanguage.vietnamese]),
  vietnameseFirst('vi-en', [BoardLanguage.vietnamese, BoardLanguage.english]);

  const _LanguageOrder(this.id, this.languages);
  final String id;
  final List<BoardLanguage> languages;

  static _LanguageOrder of(List<BoardLanguage> languages) =>
      values.firstWhere((order) => listEquals(order.languages, languages));

  String nameIn(AppLocalizations messages) => switch (this) {
    english => messages.languageOnlyEnglish,
    vietnamese => messages.languageOnlyVietnamese,
    englishFirst => messages.languageEnglishFirst,
    vietnameseFirst => messages.languageVietnameseFirst,
  };
}

/// Which languages something on the board is in.
class _LanguageOrderSection extends StatelessWidget {
  const _LanguageOrderSection({
    required this.name,
    required this.title,
    required this.help,
    required this.languages,
    required this.onSelect,
  });
  final String name;
  final String title;
  final String help;
  final List<BoardLanguage> languages;
  final ValueChanged<List<BoardLanguage>>? onSelect;

  @override
  Widget build(BuildContext context) => CaregiverSection(
    title: title,
    help: help,
    children: [
      CaregiverOptions<_LanguageOrder>(
        name: name,
        options: [
          for (final order in _LanguageOrder.values)
            CaregiverOption(
              order,
              order.nameIn(context.messages),
              id: order.id,
            ),
        ],
        selected: _LanguageOrder.of(languages),
        onSelect: switch (onSelect) {
          null => null,
          final select => (order) => select(order.languages),
        },
      ),
    ],
  );
}

/// About the choices that lack words in a language the board uses, with a
/// button that adds the words CareBridge knows. Pressing it changes no number
/// here, so no line comes or goes above a control.
class _MissingWordsSection extends StatelessWidget {
  const _MissingWordsSection({
    required this.known,
    required this.unknown,
    required this.added,
    required this.onAdd,
  });

  /// How many choices CareBridge has the missing words for.
  final int known;

  /// How many need them from a caregiver.
  final int unknown;

  /// How many got words from here before.
  final int added;

  /// Is given how many choices the button named.
  final ValueChanged<int>? onAdd;

  @override
  Widget build(BuildContext context) {
    final messages = context.messages;
    final body = caregiverBodyStyle(context);
    return CaregiverSection(
      key: const Key('languages-missing'),
      title: messages.languageMissing,
      help: messages.languageMissingHelp,
      children: [
        if (known > 0 || added > 0) ...[
          Text(messages.languageKnown, style: body),
          CaregiverButton(
            key: const Key('languages-add-words'),
            icon: Icons.playlist_add_rounded,
            label: messages.languageAddKnown(known > 0 ? known : added),
            onPressed: switch (onAdd) {
              final add? when known > 0 => () => add(known),
              _ => null,
            },
          ),
        ],
        if (unknown > 0)
          Text(
            messages.languageNotTranslated(unknown, messages.editChoices),
            style: body,
          ),
      ],
    );
  }
}

/// The languages of [board], for a link to this page.
String languagesSummary(Board board) =>
    [for (final language in board.languages.used) language.ownName].join(', ');
