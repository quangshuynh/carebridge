import 'package:material_ui/material_ui.dart';

import '../../application/care_bridge.dart';
import '../../domain/board/board_language.dart';
import '../../domain/preferences/preferences.dart';
import '../../l10n/app_localizations.dart';
import '../../services/speech_service.dart';
import '../messages.dart';
import '../widgets/caregiver_widgets.dart';
import '../widgets/phrase_preview.dart';
import '../widgets/preferences_status.dart';

/// Which of the device's voices says one language. The button to hear it stays
/// at the bottom of the screen, because a device can have dozens of voices.
class VoiceScreen extends StatelessWidget {
  const VoiceScreen({required this.app, required this.language, super.key});
  final CareBridge app;
  final BoardLanguage language;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: app.preferences,
    builder: (context, _) {
      final messages = context.messages;
      final sound = app.preferences.preferences.sound;
      return CaregiverScaffold(
        title: messages.voiceFor(_languageName(messages, language)),
        listKey: const Key('voice-list'),
        status: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            if (preferencesStatus(context, app.preferences) case final status?)
              Flexible(flex: 2, child: status),
            Flexible(
              child: PhrasePreview(
                buttonKey: const Key('voice-hear'),
                speech: app.services.speech,
                sound: sound,
                phrases: [
                  SpokenPhrase(boardMessages(language).voiceSample, language),
                ],
                isAtBottom: true,
              ),
            ),
          ],
        ),
        children: [
          Text(
            messages.voiceHelp(messages.editChoices),
            style: caregiverBodyStyle(context),
          ),
          const SizedBox(height: 24),
          _DeviceVoices(
            speech: app.services.speech,
            language: language,
            builder: (context, onDevice) => _VoiceOptions(
              language: language,
              onDevice: onDevice,
              chosen: sound.voices[language],
              onSelect: (voice) => app.preferences.updateSound(
                (sound) => sound.withVoice(language, voice),
              ),
            ),
          ),
        ],
      );
    },
  );
}

/// Opens the voices for one language and says which one is used.
class VoiceLink extends StatelessWidget {
  const VoiceLink({
    required this.app,
    required this.language,
    required this.onPressed,
    super.key,
  });
  final CareBridge app;
  final BoardLanguage language;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => _DeviceVoices(
    speech: app.services.speech,
    language: language,
    builder: (context, onDevice) => CaregiverLink(
      key: Key('languages-voice-${language.code}'),
      icon: Icons.record_voice_over_rounded,
      title: context.messages.voiceFor(
        _languageName(context.messages, language),
      ),
      value: _voiceNow(context.messages, onDevice.data),
      onPressed: onPressed,
    ),
  );

  String _voiceNow(AppLocalizations messages, List<DeviceVoice>? voices) {
    if (voices != null && voices.isEmpty) {
      return messages.voiceNone(_languageName(messages, language));
    }
    return switch (app.preferences.preferences.sound.voices[language]) {
      null => messages.voiceUsual,
      final chosen when voices != null && !voices.contains(chosen) =>
        messages.settingsValue(chosen.name, messages.voiceGone),
      final chosen => chosen.name,
    };
  }
}

/// A language's name inside a sentence.
String _languageName(AppLocalizations messages, BoardLanguage language) =>
    switch (language) {
      BoardLanguage.english => messages.languageEnglish,
      BoardLanguage.vietnamese => messages.languageVietnamese,
    };

/// The device's voices for one language. They are read again when CareBridge
/// comes back to the front, because a caregiver may just have added one.
class _DeviceVoices extends StatefulWidget {
  const _DeviceVoices({
    required this.speech,
    required this.language,
    required this.builder,
  });
  final SpeechService speech;
  final BoardLanguage language;

  /// Has no data until the voices are read for the first time.
  final AsyncWidgetBuilder<List<DeviceVoice>> builder;

  @override
  State<_DeviceVoices> createState() => _DeviceVoicesState();
}

class _DeviceVoicesState extends State<_DeviceVoices> {
  late Future<List<DeviceVoice>> _voices = _read();
  late final AppLifecycleListener _lifecycle;

  /// A failure can come before the page is drawn again and shows it, so it is
  /// not left unhandled until then.
  Future<List<DeviceVoice>> _read() =>
      widget.speech.voicesFor(widget.language)..ignore();

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () => setState(() {
        _voices = _read();
      }),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      FutureBuilder(future: _voices, builder: widget.builder);
}

class _VoiceOptions extends StatelessWidget {
  const _VoiceOptions({
    required this.language,
    required this.onDevice,
    required this.chosen,
    required this.onSelect,
  });
  final BoardLanguage language;
  final AsyncSnapshot<List<DeviceVoice>> onDevice;

  /// Null is the device's usual voice.
  final DeviceVoice? chosen;
  final ValueChanged<DeviceVoice?> onSelect;

  static CaregiverOption<DeviceVoice?> _option(
    DeviceVoice voice, {
    required String help,
  }) => CaregiverOption(
    voice,
    voice.name,
    id: '${voice.name}-${voice.localeTag}',
    help: help,
  );

  @override
  Widget build(BuildContext context) {
    final messages = context.messages;
    final bodyStyle = caregiverBodyStyle(context);
    final voices = onDevice.data;
    if (voices == null && !onDevice.hasError) {
      return Text(
        messages.voiceReading,
        key: const Key('voice-reading'),
        style: bodyStyle,
      );
    }
    final name = _languageName(messages, language);
    final chosen = this.chosen;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (voices == null) ...[
          CaregiverStatus(
            key: const Key('voice-failed'),
            message: messages.voiceFailed,
            isProblem: true,
          ),
          const SizedBox(height: 24),
        ] else if (voices.isEmpty) ...[
          CaregiverStatus(
            key: const Key('voice-none'),
            message: messages.voiceNone(name),
            isProblem: true,
          ),
          const SizedBox(height: 8),
          Text(switch (Theme.of(context).platform) {
            TargetPlatform.iOS => messages.voiceAddApple(name),
            _ => messages.voiceAddAndroid(name),
          }, style: bodyStyle),
          const SizedBox(height: 24),
        ],
        CaregiverOptions(
          name: 'voice',
          options: [
            CaregiverOption(null, messages.voiceUsual, id: 'usual'),
            for (final voice in voices ?? const <DeviceVoice>[])
              _option(voice, help: voice.localeTag),
            // Last, so no other voice moves when it is no longer listed.
            if (chosen != null && !(voices?.contains(chosen) ?? false))
              _option(
                chosen,
                help: [
                  chosen.localeTag,
                  if (voices != null) messages.voiceGone,
                ].join('. '),
              ),
          ],
          selected: chosen,
          onSelect: onSelect,
        ),
      ],
    );
  }
}
