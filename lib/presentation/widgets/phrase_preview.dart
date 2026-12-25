import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../domain/board/board_language.dart';
import '../../domain/preferences/preferences.dart';
import '../../services/speech_service.dart';
import '../messages.dart';
import 'caregiver_widgets.dart';

/// Says [phrases] when pressed, and only then, so a caregiver can hear them
/// before choosing or saving anything. Pressed again, or when its page is
/// left, it stops. What cannot be said is explained beside the button.
class PhrasePreview extends StatefulWidget {
  const PhrasePreview({
    required this.speech,
    required this.sound,
    required this.phrases,
    this.label,
    this.buttonKey,
    this.isAtBottom = false,
    super.key,
  });
  final SpeechService speech;
  final SoundPreferences sound;

  /// What to say. The button is off while there is nothing.
  final List<SpokenPhrase> phrases;

  /// Null is "Hear it".
  final String? label;
  final Key? buttonKey;

  /// Whether it is at the bottom of the screen. An explanation then goes
  /// above the button instead of below it, so the button stays in place.
  final bool isAtBottom;

  @override
  State<PhrasePreview> createState() => _PhrasePreviewState();
}

class _PhrasePreviewState extends State<PhrasePreview> {
  int _request = 0;
  bool _isPlaying = false;
  SpeechResult? _result;

  @override
  void didUpdateWidget(PhrasePreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    // What went wrong is no longer true of other words or another voice.
    if (!_isPlaying && !_saysTheSame(oldWidget)) _result = null;
  }

  bool _saysTheSame(PhrasePreview other) =>
      other.sound == widget.sound &&
      other.phrases.length == widget.phrases.length &&
      widget.phrases.every(other.phrases.contains);

  @override
  void dispose() {
    if (_isPlaying) unawaited(_silence());
    super.dispose();
  }

  Future<void> _toggle() async {
    final request = ++_request;
    if (_isPlaying) {
      setState(() => _isPlaying = false);
      return _silence();
    }
    setState(() {
      _isPlaying = true;
      _result = null;
    });
    SpeechResult result;
    try {
      result = await widget.speech.speak(widget.phrases, sound: widget.sound);
    } catch (_) {
      result = const SpeechResult(SpeechOutcome.failed);
    }
    if (!mounted || request != _request) return;
    setState(() {
      _isPlaying = false;
      _result = result;
    });
  }

  Future<void> _silence() async {
    try {
      await widget.speech.stop();
    } catch (_) {
      // Nothing more can be done; the page is usable without sound.
    }
  }

  String? _problem() {
    final messages = context.messages;
    final result = _result;
    if (result == null) return null;
    // Named the way the settings are read: "Vietnamese", "tiếng Việt".
    if (result.withoutVoice.isNotEmpty) {
      return messages.previewNoVoice(
        [
          for (final language in result.withoutVoice)
            switch (language) {
              BoardLanguage.english => messages.languageEnglish,
              BoardLanguage.vietnamese => messages.languageVietnamese,
            },
        ].join(', '),
      );
    }
    return result.outcome == SpeechOutcome.failed
        ? messages.previewFailed
        : null;
  }

  @override
  Widget build(BuildContext context) {
    final messages = context.messages;
    final problem = _problem();
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      verticalDirection: widget.isAtBottom
          ? VerticalDirection.up
          : VerticalDirection.down,
      children: [
        CaregiverSmallButton(
          key: widget.buttonKey,
          icon: _isPlaying ? Icons.stop_rounded : Icons.volume_up_rounded,
          label: _isPlaying
              ? messages.previewStop
              : widget.label ?? messages.previewHear,
          onPressed: widget.phrases.isEmpty && !_isPlaying ? null : _toggle,
        ),
        if (problem != null) ...[
          const SizedBox(height: 8),
          // Smaller where the room at the bottom of the screen is short.
          Flexible(child: CaregiverStatus(message: problem, isProblem: true)),
        ],
      ],
    );
  }
}
