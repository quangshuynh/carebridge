import 'package:material_ui/material_ui.dart';

import '../../application/care_bridge.dart';
import '../../domain/preferences/preferences.dart';
import '../../l10n/app_localizations.dart';
import '../messages.dart';
import '../widgets/caregiver_widgets.dart';
import '../widgets/phrase_preview.dart';
import '../widgets/preferences_status.dart';

/// What is heard and felt when something is chosen.
class SoundScreen extends StatelessWidget {
  const SoundScreen({required this.app, super.key});
  final CareBridge app;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([app.preferences, app.library]),
    builder: (context, _) {
      final messages = context.messages;
      final sound = app.preferences.preferences.sound;
      final update = app.preferences.updateSound;
      final spoken = app.library.active.choices.where(
        (choice) => choice.isVisible && choice.isSpoken,
      );
      final phrases = switch (spoken.firstOrNull) {
        null => null,
        final first => app.board.phrasesOf(first),
      };
      final isApple = Theme.of(context).platform == TargetPlatform.iOS;
      return CaregiverScaffold(
        title: messages.soundTitle,
        listKey: const Key('sound-list'),
        status: preferencesStatus(context, app.preferences),
        children: [
          CaregiverSwitch(
            name: 'speaks',
            icon: Icons.volume_up_rounded,
            title: messages.soundSpeaks,
            help: messages.soundSpeaksHelp,
            value: sound.speaks,
            onChanged: (value) =>
                update((sound) => sound.copyWith(speaks: value)),
          ),
          const SizedBox(height: 32),
          CaregiverSection(
            title: messages.soundVolume,
            help: [
              messages.soundVolumeHelp,
              if (isApple) messages.soundSilentApple(messages.soundSpeaks),
            ].join(' '),
            children: [
              CaregiverOptions<SpeechVolume>(
                name: 'volume',
                options: [
                  for (final volume in SpeechVolume.values)
                    CaregiverOption(volume, _volumeName(messages, volume)),
                ],
                selected: sound.volume,
                onSelect: sound.speaks
                    ? (volume) =>
                          update((sound) => sound.copyWith(volume: volume))
                    : null,
              ),
            ],
          ),
          const SizedBox(height: 32),
          CaregiverSection(
            title: messages.soundPace,
            help: messages.soundPaceHelp,
            children: [
              CaregiverOptions<SpeechPace>(
                name: 'pace',
                options: [
                  for (final pace in SpeechPace.values)
                    CaregiverOption(pace, _paceName(messages, pace)),
                ],
                selected: sound.pace,
                onSelect: sound.speaks
                    ? (pace) => update((sound) => sound.copyWith(pace: pace))
                    : null,
              ),
            ],
          ),
          if (phrases != null) ...[
            const SizedBox(height: 32),
            CaregiverSection(
              title: messages.soundTry,
              help: messages.soundTryHelp(
                phrases.map((phrase) => phrase.text).join(' '),
              ),
              children: [
                PhrasePreview(
                  buttonKey: const Key('sound-hear'),
                  speech: app.services.speech,
                  sound: sound,
                  phrases: sound.speaks ? phrases : const [],
                ),
              ],
            ),
          ],
          const SizedBox(height: 48),
          CaregiverSwitch(
            name: 'vibrates',
            icon: Icons.vibration_rounded,
            title: messages.soundVibrates,
            help: messages.soundVibratesHelp,
            value: sound.vibrates,
            onChanged: (value) =>
                update((sound) => sound.copyWith(vibrates: value)),
          ),
        ],
      );
    },
  );
}

/// Whether the board speaks and vibrates, one on each line.
String soundSummary(AppLocalizations messages, SoundPreferences sound) {
  String state(bool value) => value ? messages.stateOn : messages.stateOff;
  return [
    messages.settingsValue(messages.soundSpeaks, state(sound.speaks)),
    messages.settingsValue(messages.soundVibrates, state(sound.vibrates)),
  ].join('\n');
}

String _volumeName(AppLocalizations messages, SpeechVolume volume) =>
    switch (volume) {
      SpeechVolume.quiet => messages.soundVolumeQuiet,
      SpeechVolume.medium => messages.soundVolumeMedium,
      SpeechVolume.full => messages.soundVolumeFull,
    };

String _paceName(AppLocalizations messages, SpeechPace pace) => switch (pace) {
  SpeechPace.slower => messages.soundPaceSlower,
  SpeechPace.standard => messages.soundPaceStandard,
  SpeechPace.faster => messages.soundPaceFaster,
};
