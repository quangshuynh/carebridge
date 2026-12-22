import 'package:flutter/material.dart';

import '../../domain/board/board_choice.dart';
import '../../domain/board/board_language.dart';
import '../care_bridge_theme.dart';
import '../messages.dart';
import 'choice_picture.dart';
import 'choice_words.dart';

/// One choice on the board: its picture and words as one large button.
class CommunicationChoiceCard extends StatefulWidget {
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
  State<CommunicationChoiceCard> createState() =>
      _CommunicationChoiceCardState();
}

class _CommunicationChoiceCardState extends State<CommunicationChoiceCard> {
  bool _hasFocus = false;

  @override
  Widget build(BuildContext context) {
    final choice = widget.choice;
    final isSelected = widget.isSelected;
    final onActivate = widget.onActivate;
    final palette = CareBridgePalette.of(context);
    final labels = wordsIn(choice, widget.languages, labelOf);
    final (language, phrase) = wordsIn(
      choice,
      widget.languages,
      phraseOf,
    ).first;
    return Semantics(
      button: true,
      enabled: true,
      selected: isSelected,
      attributedLabel: spokenText(labels, separator: ', '),
      attributedHint: spokenText([
        (language, boardMessages(language).boardSays(phrase)),
      ]),
      onTap: onActivate,
      excludeSemantics: true,
      child: Material(
        color: choice.colorOption.color,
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
        child: InkWell(
          key: Key('choice-${choice.id}'),
          onTap: onActivate,
          onFocusChange: (hasFocus) => setState(() => _hasFocus = hasFocus),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final extent = constraints.biggest.shortestSide;
              final padding = (extent * 0.08).clamp(10.0, 24.0);
              final innerHeight = constraints.maxHeight - padding * 2;
              final hasPicture = choice.picture is! NoPicture;
              final words = BilingualText(
                labels,
                maxLines: hasPicture ? 2 : 3,
                style: TextStyle(
                  color: palette.ink,
                  fontSize: hasPicture
                      ? (extent * 0.15).clamp(22.0, 40.0)
                      : (extent * 0.2).clamp(24.0, 56.0),
                  fontWeight: FontWeight.w800,
                  height: 1.1,
                ),
              );
              return Stack(
                children: [
                  Positioned.fill(
                    child: Padding(
                      padding: EdgeInsets.all(padding),
                      child: hasPicture
                          ? Column(
                              children: [
                                Expanded(
                                  child: Center(
                                    child: ChoicePictureView(
                                      choice.picture,
                                      color: palette.outline,
                                      widthShare: 0.62,
                                    ),
                                  ),
                                ),
                                SizedBox(height: padding * 0.5),
                                ConstrainedBox(
                                  constraints: BoxConstraints(
                                    maxHeight: innerHeight * 0.45,
                                  ),
                                  child: words,
                                ),
                              ],
                            )
                          : Center(child: words),
                    ),
                  ),
                  if (isSelected)
                    Positioned(
                      right: 8,
                      top: 8,
                      child: _SelectedBadge(
                        size: (extent * 0.2).clamp(34.0, 52.0),
                        palette: palette,
                      ),
                    ),
                  // An inset ring, distinct in shape from the selected border
                  // and badge, shows where keyboard or switch focus is.
                  if (_hasFocus)
                    Positioned.fill(
                      child: IgnorePointer(
                        child: Padding(
                          padding: EdgeInsets.all(
                            palette.selectedBorderWidth + 2,
                          ),
                          child: DecoratedBox(
                            key: const Key('choice-focus-ring'),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: palette.focus,
                                width: 4,
                              ),
                            ),
                          ),
                        ),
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
}

class _SelectedBadge extends StatelessWidget {
  const _SelectedBadge({required this.size, required this.palette});
  final double size;
  final CareBridgePalette palette;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: palette.outline,
        shape: BoxShape.circle,
        // In high contrast a white ring keeps the black badge distinct from
        // the black selected border.
        border: palette.isHighContrast
            ? Border.all(color: palette.onSelectedSurface, width: 2)
            : null,
      ),
      child: Icon(
        Icons.check_rounded,
        key: const Key('selected-check'),
        color: palette.onSelectedSurface,
        size: size * 0.72,
      ),
    ),
  );
}
