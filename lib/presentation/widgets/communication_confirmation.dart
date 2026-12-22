import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../application/board_controller.dart';
import '../../domain/board/board_language.dart';
import '../care_bridge_theme.dart';
import '../messages.dart';
import '../preferences_scope.dart';
import 'choice_picture.dart';
import 'choice_words.dart';

/// Persistent answer to "what did I just communicate?": the chosen choice's
/// picture beside its phrase, exactly as it was when it was chosen.
///
/// It occupies a fixed area chosen by the board, never an overlay, so a new
/// phrase cannot resize it and move the choices under a finger.
class CommunicationConfirmation extends StatelessWidget {
  const CommunicationConfirmation({
    required this.message,
    required this.language,
    required this.direction,
    super.key,
  });
  final BoardMessage? message;

  /// The board's first language, for what is shown before anything is chosen.
  final BoardLanguage language;

  /// [Axis.horizontal] for a banner above the board, [Axis.vertical] for a
  /// panel beside it.
  final Axis direction;

  @override
  Widget build(BuildContext context) {
    final message = this.message;
    final isIdle = message == null;
    final phrases = isIdle
        ? [(language, boardMessages(language).boardIdle)]
        : wordsIn(message.choice, message.shownIn, phraseOf);
    final isHorizontal = direction == Axis.horizontal;
    final palette = CareBridgePalette.of(context);
    final wordScale = PreferencesScope.of(context).display.wordSize.scale;
    return Semantics(
      container: true,
      liveRegion: !isIdle,
      attributedLabel: isIdle
          ? spokenText(phrases)
          : spokenText([
              (
                phrases.first.$1,
                boardMessages(phrases.first.$1).boardSelected(phrases.first.$2),
              ),
              ...phrases.skip(1),
            ]),
      excludeSemantics: true,
      child: AnimatedContainer(
        key: const Key('confirmation-banner'),
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 150),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isIdle ? palette.surface : palette.selectedSurface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: palette.confirmationBorder,
            width: palette.confirmationBorderWidth,
          ),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final visualSize = isHorizontal
                ? math.min(constraints.maxHeight, 96.0)
                : math.min(constraints.maxWidth * 0.6, 120.0);
            // The phrase grows with the space given to it, so tablets show
            // it as prominently as the choice labels.
            final phraseSize =
                wordScale *
                (isHorizontal
                    ? (constraints.maxHeight * 0.4).clamp(22.0, 40.0)
                    : (constraints.maxWidth * 0.14).clamp(22.0, 34.0));
            final text = BilingualText(
              phrases,
              key: const Key('confirmation-phrase'),
              maxLines: isHorizontal ? 3 : 5,
              minFontSize: 16,
              textAlign: isHorizontal ? TextAlign.start : TextAlign.center,
              style: TextStyle(
                color: isIdle ? palette.ink : palette.onSelectedSurface,
                fontSize: isIdle ? phraseSize * 0.85 : phraseSize,
                fontWeight: isIdle ? FontWeight.w600 : FontWeight.w800,
                height: 1.15,
              ),
            );
            final visual = _MessagePicture(message: message, size: visualSize);
            return isHorizontal
                ? Row(
                    children: [
                      visual,
                      const SizedBox(width: 16),
                      Expanded(
                        child: Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: text,
                        ),
                      ),
                    ],
                  )
                : Column(
                    children: [
                      visual,
                      const SizedBox(height: 12),
                      Expanded(
                        child: Align(alignment: Alignment.center, child: text),
                      ),
                    ],
                  );
          },
        ),
      ),
    );
  }
}

class _MessagePicture extends StatelessWidget {
  const _MessagePicture({required this.message, required this.size});
  final BoardMessage? message;
  final double size;

  @override
  Widget build(BuildContext context) {
    final palette = CareBridgePalette.of(context);
    const key = Key('confirmation-visual');
    // High contrast outlines the picture so it stands apart from both the
    // white idle area and the black selected area.
    Border border(Color color) => palette.isHighContrast
        ? Border.all(color: color, width: 2)
        : const Border();
    if (message case final message?) {
      return ChoiceSwatch(
        key: key,
        choice: message.choice,
        size: size,
        border: border(palette.onSelectedSurface),
      );
    }
    return Container(
      key: key,
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: palette.idleVisual,
        borderRadius: BorderRadius.circular(size * 0.22),
        border: border(palette.outline),
      ),
      child: Icon(
        Icons.touch_app_rounded,
        color: palette.outline,
        size: size * 0.66,
      ),
    );
  }
}
