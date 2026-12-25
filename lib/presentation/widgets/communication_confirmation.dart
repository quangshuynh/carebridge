import 'dart:math' as math;

import 'package:flutter/semantics.dart' show AttributedString;
import 'package:material_ui/material_ui.dart';

import '../../application/board_controller.dart';
import '../../domain/board/board_language.dart';
import '../care_bridge_theme.dart';
import '../messages.dart';
import '../preferences_scope.dart';
import 'choice_picture.dart';
import 'choice_words.dart';
import 'press_area.dart';
import 'press_detector.dart';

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
    this.onStop,
    super.key,
  });
  final BoardMessage? message;

  /// The board's first language, for what is shown before anything is chosen.
  final BoardLanguage language;

  /// [Axis.horizontal] for a banner above the board, [Axis.vertical] for a
  /// panel beside it.
  final Axis direction;

  /// Stops the phrase being said. Null while nothing is.
  final VoidCallback? onStop;

  @override
  Widget build(BuildContext context) {
    final message = this.message;
    final isIdle = message == null;
    final phrases = _phrases(message, language);
    final isHorizontal = direction == Axis.horizontal;
    final palette = CareBridgePalette.of(context);
    final wordScale = PreferencesScope.of(context).display.wordSize.scale;
    return _Announcement(
      message: message,
      phrases: phrases,
      child: _StopArea(
        onStop: onStop,
        focusColor: isIdle ? palette.focus : palette.onSelectedSurface,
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
                  : [
                      constraints.maxWidth * 0.6,
                      constraints.maxHeight * 0.5,
                      120.0,
                    ].reduce(math.min);
              // The phrase grows with the space given to it, so tablets show
              // it as prominently as the choice labels.
              final phraseSize =
                  wordScale *
                  (isHorizontal
                      ? (constraints.maxHeight * 0.4).clamp(22.0, 40.0)
                      : (constraints.maxWidth * 0.14).clamp(22.0, 34.0));
              final text = ExcludeSemantics(
                child: BilingualText(
                  phrases,
                  key: const Key('confirmation-phrase'),
                  maxLines: 6,
                  minFontSize: 16,
                  minFontSizeAlone: 12,
                  textAlign: isHorizontal ? TextAlign.start : TextAlign.center,
                  style: TextStyle(
                    color: isIdle ? palette.ink : palette.onSelectedSurface,
                    fontSize: isIdle ? phraseSize * 0.85 : phraseSize,
                    fontWeight: isIdle ? FontWeight.w600 : FontWeight.w800,
                    height: 1.15,
                  ),
                ),
              );
              final visual = Stack(
                clipBehavior: Clip.none,
                children: [
                  ExcludeSemantics(
                    child: _MessagePicture(message: message, size: visualSize),
                  ),
                  if (onStop case final onStop?)
                    Positioned.fill(
                      child: _StopMark(
                        onStop: onStop,
                        language: phrases.first.$1,
                        size: (visualSize * 0.46).clamp(30.0, 48.0),
                      ),
                    ),
                ],
              );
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
                          child: Align(
                            alignment: Alignment.center,
                            child: text,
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

/// Takes the place of the message when the caregiver turned it off. Screen
/// readers still say what was chosen, and speech can still be stopped.
class HiddenConfirmation extends StatelessWidget {
  const HiddenConfirmation({
    required this.message,
    required this.language,
    this.onStop,
    super.key,
  });
  final BoardMessage? message;
  final BoardLanguage language;
  final VoidCallback? onStop;

  @override
  Widget build(BuildContext context) {
    final phrases = _phrases(message, language);
    return _Announcement(
      message: message,
      phrases: phrases,
      child: Align(
        alignment: AlignmentDirectional.topStart,
        child: SizedBox.square(
          dimension: 56,
          child: _StopArea(
            onStop: onStop,
            focusColor: CareBridgePalette.of(context).focus,
            child: switch (onStop) {
              null => const SizedBox.expand(),
              final onStop => _StopMark(
                onStop: onStop,
                language: phrases.first.$1,
                size: 56,
              ),
            },
          ),
        ),
      ),
    );
  }
}

List<(BoardLanguage, String)> _phrases(
  BoardMessage? message,
  BoardLanguage language,
) => message == null
    ? [(language, boardMessages(language).boardIdle)]
    : wordsIn(message.choice, message.shownIn, phraseOf);

AttributedString _announcement(
  BoardMessage? message,
  List<(BoardLanguage, String)> phrases,
) {
  if (message == null) return spokenText(phrases);
  final (language, phrase) = phrases.first;
  return spokenText([
    (language, boardMessages(language).boardSelected(phrase)),
    ...phrases.skip(1),
  ]);
}

/// What a screen reader says of the message: every choice as it is made, and
/// that the message was taken back, but nothing before the first choice.
class _Announcement extends StatefulWidget {
  const _Announcement({
    required this.message,
    required this.phrases,
    required this.child,
  });
  final BoardMessage? message;
  final List<(BoardLanguage, String)> phrases;
  final Widget child;

  @override
  State<_Announcement> createState() => _AnnouncementState();
}

class _AnnouncementState extends State<_Announcement> {
  late bool _isLive = widget.message != null;

  @override
  void didUpdateWidget(_Announcement oldWidget) {
    super.didUpdateWidget(oldWidget);
    _isLive |= widget.message != null;
  }

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    explicitChildNodes: true,
    liveRegion: _isLive,
    attributedLabel: _announcement(widget.message, widget.phrases),
    child: widget.child,
  );
}

/// While a phrase is said, a touch anywhere on [child] stops it, and so does
/// a key or switch pressed on it.
class _StopArea extends StatefulWidget {
  const _StopArea({
    required this.onStop,
    required this.focusColor,
    required this.child,
  });
  final VoidCallback? onStop;
  final Color focusColor;
  final Widget child;

  @override
  State<_StopArea> createState() => _StopAreaState();
}

class _StopAreaState extends State<_StopArea> {
  bool _hasFocus = false;

  @override
  Widget build(BuildContext context) => Actions(
    actions: {
      ActivateIntent: CallbackAction<ActivateIntent>(
        onInvoke: (_) {
          widget.onStop?.call();
          return null;
        },
      ),
    },
    child: Focus(
      // A phrase that ends keeps a keyboard or switch here instead of
      // sending it elsewhere.
      canRequestFocus: widget.onStop != null || _hasFocus,
      includeSemantics: false,
      onFocusChange: (hasFocus) => setState(() => _hasFocus = hasFocus),
      child: PressDetector(
        onPressed: widget.onStop,
        builder: (context, _) => Stack(
          fit: StackFit.passthrough,
          children: [
            widget.child,
            if (_hasFocus)
              Positioned.fill(
                child: InnerRing(
                  key: const Key('stop-focus-ring'),
                  inset: 4,
                  color: widget.focusColor,
                ),
              ),
          ],
        ),
      ),
    ),
  );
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

/// Shows that a phrase is being said, and stops it. It is laid over the
/// corner of the picture, so nothing moves when speech begins or ends.
class _StopMark extends StatelessWidget {
  const _StopMark({
    required this.onStop,
    required this.language,
    required this.size,
  });
  final VoidCallback onStop;
  final BoardLanguage language;
  final double size;

  @override
  Widget build(BuildContext context) {
    final palette = CareBridgePalette.of(context);
    return Semantics(
      container: true,
      button: true,
      attributedLabel: spokenText([
        (language, boardMessages(language).boardStop),
      ]),
      onTap: onStop,
      excludeSemantics: true,
      child: Align(
        alignment: Alignment.bottomRight,
        child: FractionalTranslation(
          translation: const Offset(0.12, 0.12),
          child: Container(
            key: const Key('stop-speaking'),
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: palette.surface,
              shape: BoxShape.circle,
              border: Border.all(color: palette.outline, width: 3),
            ),
            child: Icon(
              Icons.stop_rounded,
              color: palette.outline,
              size: size * 0.7,
            ),
          ),
        ),
      ),
    );
  }
}
