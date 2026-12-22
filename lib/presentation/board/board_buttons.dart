import 'package:material_ui/material_ui.dart';

import '../../application/board_controller.dart';
import '../../domain/board/board_language.dart';
import '../../domain/board/board_page.dart';
import '../care_bridge_theme.dart';
import '../messages.dart';
import '../widgets/choice_picture.dart';
import '../widgets/choice_words.dart';
import '../widgets/fitted_text.dart';
import '../widgets/press_area.dart';
import 'board_plan.dart';

/// One of the board's buttons besides its choices, or the sign that shows
/// which page is open.
class BoardButtonView extends StatelessWidget {
  const BoardButtonView({
    required this.button,
    required this.controller,
    required this.turn,
    required this.turns,
    super.key,
  });
  final BoardButton button;
  final BoardController controller;

  /// Which part of the open page is shown, from 0, and how many it has.
  final int turn;
  final int turns;

  @override
  Widget build(BuildContext context) {
    final language = controller.board.languages.shown.first;
    final messages = boardMessages(language);
    Widget pageButton(BoardPage page, IconData icon, String label) => _Button(
      key: Key('board-${button.name}'),
      icon: icon,
      label: label,
      language: language,
      isOpen: controller.page == page,
      onPressed: controller.page == page
          ? null
          : () => controller.openPage(page),
    );
    return switch (button) {
      BoardButton.back => _Button(
        key: const Key('board-back'),
        icon: Icons.arrow_back_rounded,
        label: messages.boardBack,
        language: language,
        onPressed: controller.canGoBack ? controller.goBack : null,
      ),
      BoardButton.place => _PlaceSign(
        controller: controller,
        language: language,
        turn: turn,
        turns: turns,
      ),
      BoardButton.favorites => pageButton(
        BoardPage.favorites,
        Icons.star_rounded,
        messages.boardFavorites,
      ),
      BoardButton.recent => pageButton(
        BoardPage.recent,
        Icons.history_rounded,
        messages.boardRecent,
      ),
      BoardButton.clear => _Button(
        key: const Key('board-clear'),
        icon: Icons.close_rounded,
        label: messages.boardClear,
        language: language,
        onPressed: controller.message == null ? null : controller.clearMessage,
      ),
      BoardButton.previous => _Button(
        key: const Key('board-previous'),
        icon: Icons.chevron_left_rounded,
        label: messages.boardPrevious,
        language: language,
        onPressed: turn > 0 ? () => controller.turnTo(turn - 1) : null,
      ),
      BoardButton.next => _Button(
        key: const Key('board-next'),
        icon: Icons.chevron_right_rounded,
        label: messages.boardNext,
        language: language,
        onPressed: turn < turns - 1 ? () => controller.turnTo(turn + 1) : null,
      ),
    };
  }
}

class _Button extends StatefulWidget {
  const _Button({
    required this.icon,
    required this.label,
    required this.language,
    required this.onPressed,
    this.isOpen = false,
    super.key,
  });
  final IconData icon;
  final String label;
  final BoardLanguage language;

  /// Null while there is nothing for it to do.
  final VoidCallback? onPressed;

  /// Whether the page it opens is the one shown.
  final bool isOpen;

  @override
  State<_Button> createState() => _ButtonState();
}

class _ButtonState extends State<_Button> {
  bool _hasFocus = false;

  @override
  Widget build(BuildContext context) {
    final palette = CareBridgePalette.of(context);
    final isEnabled = widget.onPressed != null;
    final color = isEnabled || widget.isOpen
        ? palette.outline
        : palette.outline.withValues(alpha: 0.38);
    return Semantics(
      container: true,
      button: true,
      enabled: isEnabled,
      selected: widget.isOpen ? true : null,
      attributedLabel: spokenText([(widget.language, widget.label)]),
      onTap: widget.onPressed,
      excludeSemantics: true,
      child: Focus(
        canRequestFocus: false,
        skipTraversal: true,
        onFocusChange: (hasFocus) => setState(() => _hasFocus = hasFocus),
        child: Material(
          color: palette.surface,
          animationDuration: Duration.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(
              color: widget.isOpen ? palette.outline : palette.idleBorder,
              width: widget.isOpen
                  ? palette.idleBorderWidth + 2
                  : palette.idleBorderWidth,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: PressArea(
            // A button that was just pressed for the last time keeps a
            // keyboard or switch on it instead of sending it elsewhere.
            canRequestFocus: isEnabled || _hasFocus,
            onPressed: widget.onPressed ?? () {},
            color: palette.ink,
            focusRing: InnerRing(
              inset: palette.idleBorderWidth + 1,
              color: palette.focus,
            ),
            child: _IconAndWord(
              icon: Icon(widget.icon, color: color),
              word: widget.label,
              language: widget.language,
              color: color,
            ),
          ),
        ),
      ),
    );
  }
}

/// Shows which page is open, and which part of it, in the same place on
/// every page. A screen reader is told when it changes.
class _PlaceSign extends StatelessWidget {
  const _PlaceSign({
    required this.controller,
    required this.language,
    required this.turn,
    required this.turns,
  });
  final BoardController controller;
  final BoardLanguage language;
  final int turn;
  final int turns;

  @override
  Widget build(BuildContext context) {
    final palette = CareBridgePalette.of(context);
    final messages = boardMessages(language);
    final page = controller.page;
    final folder = page.folderId == null
        ? null
        : controller.board.byId(page.folderId!);
    final (nameLanguage, name) = switch (page.kind) {
      BoardPageKind.home => (language, messages.boardMainPage),
      // A folder may have a name in only one of the board's languages.
      BoardPageKind.folder => wordsIn(
        folder!,
        controller.board.languages.shown,
        labelOf,
      ).first,
      BoardPageKind.favorites => (language, messages.boardFavorites),
      BoardPageKind.recent => (language, messages.boardRecent),
    };
    return Semantics(
      container: true,
      liveRegion: true,
      attributedLabel: spokenText([
        (nameLanguage, name),
        if (turns > 1) (language, messages.boardPart(turn + 1, turns)),
      ], separator: '. '),
      excludeSemantics: true,
      child: _IconAndWord(
        key: const Key('board-place'),
        icon: folder == null
            ? Icon(switch (page.kind) {
                BoardPageKind.favorites => Icons.star_rounded,
                BoardPageKind.recent => Icons.history_rounded,
                _ => Icons.home_rounded,
              }, color: palette.outline)
            : ChoiceSwatch(choice: folder, size: 40),
        word: turns > 1 ? '${turn + 1} / $turns' : name,
        language: nameLanguage,
        color: palette.outline,
        isName: true,
      ),
    );
  }
}

class _IconAndWord extends StatelessWidget {
  const _IconAndWord({
    required this.icon,
    required this.word,
    required this.language,
    required this.color,
    this.isName = false,
    super.key,
  });
  final Widget icon;
  final String word;
  final BoardLanguage language;
  final Color color;

  /// Whether [word] is a name, which may be as long as a caregiver made it.
  /// It gets a second line and more of the width.
  final bool isName;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => Padding(
      padding: EdgeInsets.symmetric(horizontal: isName ? 0 : 5, vertical: 6),
      child: Column(
        children: [
          Expanded(child: FittedBox(child: icon)),
          const SizedBox(height: 1),
          ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: constraints.maxHeight * (isName ? 0.44 : 0.36),
            ),
            child: FittedText(
              word,
              maxLines: isName ? 2 : 1,
              minFontSize: isName ? 10 : 11,
              style: TextStyle(
                locale: language.locale,
                color: color,
                fontSize: (constraints.maxHeight * 0.22).clamp(14, 18),
                fontWeight: FontWeight.w700,
                height: 1.15,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
