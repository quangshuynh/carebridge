import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart' show AttributedString;

import '../../domain/board/board_choice.dart';
import '../../domain/board/board_language.dart';
import '../../domain/preferences/preferences.dart';
import '../care_bridge_theme.dart';
import '../messages.dart';
import '../preferences_scope.dart';
import 'choice_picture.dart';
import 'choice_words.dart';
import 'press_area.dart';

/// One choice on the board: its picture and words as one large button.
class CommunicationChoiceCard extends StatelessWidget {
  const CommunicationChoiceCard({
    required this.choice,
    required this.languages,
    required this.isSelected,
    required this.onActivate,
    super.key,
  });
  final BoardChoice choice;

  /// The languages its words are shown in, the most prominent first.
  final List<BoardLanguage> languages;
  final bool isSelected;
  final VoidCallback onActivate;

  @override
  Widget build(BuildContext context) {
    final palette = CareBridgePalette.of(context);
    final colors = CardColors.of(context, choice);
    final labels = wordsIn(choice, languages, labelOf);
    return Semantics(
      button: true,
      enabled: true,
      selected: isSelected,
      attributedLabel: spokenText(labels, separator: ', '),
      attributedHint: _hint(),
      onTap: onActivate,
      excludeSemantics: true,
      child: Material(
        color: colors.background,
        // Selection appears at once rather than easing in.
        animationDuration: Duration.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(
            color: isSelected ? palette.outline : palette.idleBorder,
            width: isSelected
                ? palette.selectedBorderWidth
                : palette.idleBorderWidth,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: PressArea(
          inkKey: Key('choice-${choice.id}'),
          onPressed: onActivate,
          color: colors.ink,
          // An inset ring, distinct in shape from the selected border and
          // mark, shows where keyboard or switch focus is.
          focusRing: InnerRing(
            key: const Key('choice-focus-ring'),
            inset: palette.selectedBorderWidth + 2,
            color: colors.focus,
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final markSize = (constraints.biggest.shortestSide * 0.2).clamp(
                34.0,
                52.0,
              );
              return Stack(
                fit: StackFit.expand,
                children: [
                  _CardFace(
                    choice: choice,
                    labels: labels,
                    colors: colors,
                    size: constraints.biggest,
                  ),
                  // The light border of a dark board would run into a light
                  // card without a line between them.
                  if (isSelected && palette.isDark)
                    InnerRing(
                      inset: palette.selectedBorderWidth,
                      color: palette.background,
                      width: 3,
                    ),
                  if (choice.opensFolder)
                    Positioned(
                      left: 8,
                      top: 8,
                      child: _CardMark(
                        key: const Key('folder-mark'),
                        icon: Icons.grid_view_rounded,
                        size: markSize,
                        colors: colors,
                        shape: BoxShape.rectangle,
                      ),
                    ),
                  if (isSelected)
                    Positioned(
                      right: 8,
                      top: 8,
                      child: _CardMark(
                        icon: Icons.check_rounded,
                        iconKey: const Key('selected-check'),
                        size: markSize,
                        colors: colors,
                        shape: BoxShape.circle,
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  /// What choosing it does: the phrase it says, more choices, or both.
  AttributedString _hint() {
    final (language, phrase) = wordsIn(choice, languages, phraseOf).first;
    final messages = boardMessages(language);
    return spokenText([
      if (choice.isSpoken) (language, messages.boardSays(phrase)),
      if (choice.opensFolder) (language, messages.boardOpensMore),
    ]);
  }
}

/// The picture and words, as large as the card and the caregiver's
/// preferences allow.
class _CardFace extends StatelessWidget {
  const _CardFace({
    required this.choice,
    required this.labels,
    required this.colors,
    required this.size,
  });
  final BoardChoice choice;
  final List<(BoardLanguage, String)> labels;
  final CardColors colors;
  final Size size;

  /// A card wider than this many times its height, such as a quick answer on
  /// a tablet, has its words beside the picture instead of below it.
  static const _wideAspect = 2.0;

  @override
  Widget build(BuildContext context) {
    final DisplayPreferences(
      :wordSize,
      :pictureSize,
      :cardContent,
    ) = PreferencesScope.of(context)
        .display;
    final showsPicture =
        choice.picture is! NoPicture && cardContent != CardContent.words;
    // A choice without a picture is never left blank.
    final showsWords = !showsPicture || cardContent != CardContent.pictures;
    final isWide = size.width > size.height * _wideAspect;
    final extent = size.shortestSide;
    final padding = (extent * 0.08).clamp(8.0, 24.0);
    final gap = padding * 0.5;
    final fontSize = showsPicture
        ? (extent * (isWide ? 0.24 : 0.15)).clamp(22.0, 40.0)
        : (extent * 0.2).clamp(24.0, 56.0);
    final words = BilingualText(
      labels,
      maxLines: showsPicture ? 2 : 3,
      style: TextStyle(
        color: colors.ink,
        fontSize: fontSize * wordSize.scale,
        fontWeight: FontWeight.w800,
        height: 1.1,
      ),
    );
    final picture = ChoicePictureView(
      choice.picture,
      color: colors.picture,
      widthShare: pictureSize.widthShare,
    );
    return Padding(
      padding: EdgeInsets.all(padding),
      child: switch ((showsPicture, showsWords)) {
        (false, _) => Center(child: words),
        (true, false) => Center(child: picture),
        (true, true) when isWide => Row(
          children: [
            SizedBox(
              width: size.height,
              child: Center(child: picture),
            ),
            SizedBox(width: gap),
            Expanded(child: Center(child: words)),
          ],
        ),
        (true, true) => Column(
          children: [
            Expanded(child: Center(child: picture)),
            SizedBox(height: gap),
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: (size.height - padding * 2) * _wordsShare(wordSize),
              ),
              child: words,
            ),
          ],
        ),
      },
    );
  }

  /// The most of a card's height its words take from the picture.
  static double _wordsShare(WordSize size) => switch (size) {
    WordSize.standard => 0.45,
    WordSize.large => 0.52,
    WordSize.largest => 0.6,
  };
}

/// A sign in a card's corner, told apart by its shape and place as well as
/// by what it shows.
class _CardMark extends StatelessWidget {
  const _CardMark({
    required this.icon,
    required this.size,
    required this.colors,
    required this.shape,
    this.iconKey,
    super.key,
  });
  final IconData icon;
  final double size;
  final CardColors colors;
  final BoxShape shape;
  final Key? iconKey;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: colors.picture,
      shape: shape,
      borderRadius: shape == BoxShape.rectangle
          ? BorderRadius.circular(size * 0.28)
          : null,
      // In high contrast a ring keeps the mark distinct from the selected
      // border, which has the same color.
      border: CareBridgePalette.of(context).isHighContrast
          ? Border.all(color: colors.onPicture, width: 2)
          : null,
    ),
    child: Icon(icon, key: iconKey, color: colors.onPicture, size: size * 0.72),
  );
}
