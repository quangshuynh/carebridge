import 'dart:math' as math;

import 'package:flutter/semantics.dart' show AttributedString;
import 'package:material_ui/material_ui.dart';

import '../../domain/board/board_choice.dart';
import '../../domain/board/board_language.dart';
import '../../domain/preferences/preferences.dart';
import '../care_bridge_theme.dart';
import '../messages.dart';
import '../preferences_scope.dart';
import 'choice_picture.dart';
import 'choice_words.dart';
import 'focus_ring.dart';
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
      child: FocusRing(
        radius: _radius,
        ringKey: const Key('choice-focus-ring'),
        child: Material(
          color: colors.background,
          // Selection appears at once rather than easing in.
          animationDuration: Duration.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(_radius),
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
            child: LayoutBuilder(
              builder: (context, constraints) {
                final size = constraints.biggest;
                final isWide = _isWide(size);
                final markSize = (size.shortestSide * 0.2).clamp(
                  math.min<double>(34, size.shortestSide * 0.3),
                  52.0,
                );
                final markInset = markSize < 34 ? 5.0 : 8.0;
                final markExtent = markInset + markSize;
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    _CardFace(
                      choice: choice,
                      labels: labels,
                      colors: colors,
                      size: size,
                      isWide: isWide,
                      marks: isWide
                          ? EdgeInsets.only(left: markExtent)
                          : EdgeInsets.only(top: markExtent),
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
                        left: 6,
                        top: 6,
                        child: _CardMark(
                          key: const Key('folder-mark'),
                          icon: Icons.grid_view_rounded,
                          // Smaller, because it is always there and must leave
                          // the picture clear.
                          size: markSize * 0.7,
                          colors: colors,
                          shape: BoxShape.rectangle,
                        ),
                      ),
                    if (isSelected)
                      // Never over the words.
                      Positioned(
                        right: isWide ? null : markInset,
                        top: isWide ? null : markInset,
                        left: isWide ? markInset : null,
                        bottom: isWide ? markInset : null,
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
      ),
    );
  }

  static const _radius = 24.0;

  /// Wide cards, such as quick answers on a tablet, have their words beside
  /// the picture instead of below it, and so do cards too low for both.
  static bool _isWide(Size size) =>
      size.width > size.height * (size.height < 76 ? 1.2 : 2);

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
    required this.isWide,
    required this.marks,
  });
  final BoardChoice choice;
  final List<(BoardLanguage, String)> labels;
  final CardColors colors;
  final Size size;
  final bool isWide;

  /// The side of the card on which its marks are.
  final EdgeInsets marks;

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
    final extent = size.shortestSide;
    final isSmall = extent < 100;
    // The selected border, and the line inside it on a dark board, never
    // touch the words.
    final palette = CareBridgePalette.of(context);
    final border = palette.selectedBorderWidth + (palette.isDark ? 5 : 2);
    final padding = (extent * 0.08).clamp(border, 24.0);
    final gap = isSmall ? 2.0 : padding * 0.5;
    final fontSize = showsPicture
        ? (extent * (isWide ? 0.24 : 0.15)).clamp(isSmall ? 18.0 : 22.0, 40.0)
        : (extent * 0.2).clamp(24.0, 56.0);
    final words = BilingualText(
      labels,
      maxLines: _maxLines,
      minFontSize: _minFontSize,
      style: TextStyle(
        color: colors.ink,
        fontSize: fontSize * wordSize.scale,
        fontWeight: FontWeight.w800,
        height: _lineHeight,
      ),
    );
    // Without a picture the words have the card to themselves, and a mark
    // would cover some of their letters.
    final wordsAlone = CustomSingleChildLayout(
      delegate: _BesideMarks(
        left: math.max(0, marks.left + 2 - padding),
        top: math.max(0, marks.top + 2 - padding),
      ),
      child: words,
    );
    final picture = ChoicePictureView(
      choice.picture,
      color: colors.picture,
      // A small card has no space to leave around it.
      widthShare: isSmall ? 0.95 : pictureSize.widthShare,
      whenMissing: showsWords ? null : wordsAlone,
    );
    return Padding(
      padding: EdgeInsets.all(padding),
      child: switch ((showsPicture, showsWords)) {
        (false, _) => wordsAlone,
        (true, false) => Center(child: picture),
        (true, true) when isWide => Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: math.min(size.height, size.width * 0.36),
              child: Center(child: picture),
            ),
            SizedBox(width: gap),
            Flexible(child: words),
          ],
        ),
        (true, true) => Column(
          children: [
            Expanded(child: Center(child: picture)),
            SizedBox(height: gap),
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: math.max(
                  (size.height - padding * 2) * _wordsShare(wordSize),
                  // On the smallest cards the longest words need more than
                  // their share to be shown whole, up to where the marks are.
                  math.min(
                    (_maxLines * _minFontSize * _lineHeight).ceilToDouble(),
                    size.height - padding - marks.top - 2,
                  ),
                ),
              ),
              child: words,
            ),
          ],
        ),
      },
    );
  }

  static const _maxLines = 3;
  static const _minFontSize = 11.0;
  static const _lineHeight = 1.1;

  /// The most of a card's height its words take from the picture.
  static double _wordsShare(WordSize size) => switch (size) {
    WordSize.standard => 0.47,
    WordSize.large => 0.52,
    WordSize.largest => 0.6,
  };
}

/// Centers a card's words, though never where its marks are. The words stay
/// where they are when a mark appears.
class _BesideMarks extends SingleChildLayoutDelegate {
  const _BesideMarks({required this.left, required this.top});
  final double left;
  final double top;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      constraints.loosen().deflate(EdgeInsets.only(left: left, top: top));

  @override
  Offset getPositionForChild(Size size, Size childSize) => Offset(
    math.max(left, (size.width - childSize.width) / 2),
    math.max(top, (size.height - childSize.height) / 2),
  );

  @override
  bool shouldRelayout(_BesideMarks oldDelegate) =>
      left != oldDelegate.left || top != oldDelegate.top;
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
      // A ring keeps the mark distinct from what has the same color: in high
      // contrast the selected border, otherwise a picture that reaches under
      // it. That one is around the mark, where there are never any words.
      border: CareBridgePalette.of(context).isHighContrast
          ? Border.all(color: colors.onPicture, width: 2)
          : Border.all(
              color: colors.background,
              width: 2,
              strokeAlign: BorderSide.strokeAlignOutside,
            ),
    ),
    child: Icon(icon, key: iconKey, color: colors.onPicture, size: size * 0.72),
  );
}
