import 'package:material_ui/material_ui.dart';

import '../../application/board_controller.dart';
import '../../application/care_bridge.dart';
import '../../domain/board/board.dart';
import '../../domain/preferences/preferences.dart';
import '../../l10n/app_localizations.dart';
import '../care_bridge_theme.dart';
import '../messages.dart';
import '../widgets/caregiver_widgets.dart';
import '../widgets/communication_choice_card.dart';
import '../widgets/communication_confirmation.dart';
import '../widgets/preferences_status.dart';

/// How the board looks, under a picture of it that follows every change.
class LookScreen extends StatelessWidget {
  const LookScreen({required this.app, super.key});
  final CareBridge app;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([app.preferences, app.library]),
    builder: (context, _) {
      final messages = context.messages;
      final display = app.preferences.preferences.display;
      final update = app.preferences.updateDisplay;
      return CaregiverScaffold(
        title: messages.lookTitle,
        listKey: const Key('look-list'),
        status: preferencesStatus(context, app.preferences),
        children: [
          _BoardPicture(
            board: app.library.active,
            showsMessage: display.showsMessage,
          ),
          const SizedBox(height: 32),
          CaregiverSection(
            title: messages.lookWordSize,
            help: messages.lookWordSizeHelp,
            children: [
              CaregiverOptions(
                name: 'word-size',
                options: [
                  for (final size in WordSize.values)
                    CaregiverOption(size, _wordSizeName(messages, size)),
                ],
                selected: display.wordSize,
                onSelect: (size) =>
                    update((display) => display.copyWith(wordSize: size)),
              ),
            ],
          ),
          const SizedBox(height: 32),
          CaregiverSection(
            title: messages.lookPictureSize,
            children: [
              CaregiverOptions(
                name: 'picture-size',
                options: [
                  for (final size in PictureSize.values)
                    CaregiverOption(size, _pictureSizeName(messages, size)),
                ],
                selected: display.pictureSize,
                onSelect: (size) =>
                    update((display) => display.copyWith(pictureSize: size)),
              ),
            ],
          ),
          const SizedBox(height: 32),
          CaregiverSection(
            title: messages.lookContent,
            help: messages.lookContentHelp,
            children: [
              CaregiverOptions(
                name: 'card-content',
                options: [
                  for (final content in CardContent.values)
                    CaregiverOption(content, _contentName(messages, content)),
                ],
                selected: display.cardContent,
                onSelect: (content) =>
                    update((display) => display.copyWith(cardContent: content)),
              ),
            ],
          ),
          const SizedBox(height: 32),
          CaregiverSwitch(
            name: 'card-colors',
            icon: Icons.palette_rounded,
            title: messages.lookColors,
            help: messages.lookColorsHelp,
            value: display.cardColors,
            onChanged: (value) =>
                update((display) => display.copyWith(cardColors: value)),
          ),
          const SizedBox(height: 12),
          CaregiverSwitch(
            name: 'dark-background',
            icon: Icons.dark_mode_rounded,
            title: messages.lookDark,
            help: messages.lookDarkHelp,
            value: display.darkBackground,
            onChanged: (value) =>
                update((display) => display.copyWith(darkBackground: value)),
          ),
          const SizedBox(height: 12),
          CaregiverSwitch(
            name: 'shows-message',
            icon: Icons.chat_rounded,
            title: messages.lookMessage,
            help: messages.lookMessageHelp,
            value: display.showsMessage,
            onChanged: (value) =>
                update((display) => display.copyWith(showsMessage: value)),
          ),
          const SizedBox(height: 12),
          CaregiverSwitch(
            name: 'reduces-motion',
            icon: Icons.motion_photos_off_rounded,
            title: messages.lookMotion,
            help: messages.lookMotionHelp,
            value: display.reducesMotion,
            onChanged: (value) =>
                update((display) => display.copyWith(reducesMotion: value)),
          ),
        ],
      );
    },
  );
}

/// What on this page is not as it is at first, one thing on each line.
String lookSummary(AppLocalizations messages, DisplayPreferences display) {
  const standard = DisplayPreferences();
  final changes = [
    if (display.wordSize != standard.wordSize)
      (messages.lookWordSize, _wordSizeName(messages, display.wordSize)),
    if (display.pictureSize != standard.pictureSize)
      (
        messages.lookPictureSize,
        _pictureSizeName(messages, display.pictureSize),
      ),
    if (display.cardContent != standard.cardContent)
      (messages.lookContent, _contentName(messages, display.cardContent)),
    if (!display.cardColors) (messages.lookColors, messages.stateOff),
    if (display.darkBackground) (messages.lookDark, messages.stateOn),
    if (!display.showsMessage) (messages.lookMessage, messages.stateOff),
    if (display.reducesMotion) (messages.lookMotion, messages.stateOn),
  ];
  if (changes.isEmpty) return messages.settingsStandard;
  return [
    for (final (name, value) in changes) messages.settingsValue(name, value),
  ].join('\n');
}

String _wordSizeName(AppLocalizations messages, WordSize size) =>
    switch (size) {
      WordSize.standard => messages.lookSizeStandard,
      WordSize.large => messages.lookSizeLarge,
      WordSize.largest => messages.lookSizeLargest,
    };

String _pictureSizeName(AppLocalizations messages, PictureSize size) =>
    switch (size) {
      PictureSize.small => messages.lookSizeSmall,
      PictureSize.standard => messages.lookSizeStandard,
      PictureSize.large => messages.lookSizeLarge,
    };

String _contentName(AppLocalizations messages, CardContent content) =>
    switch (content) {
      CardContent.picturesAndWords => messages.lookContentBoth,
      CardContent.pictures => messages.lookContentPictures,
      CardContent.words => messages.lookContentWords,
    };

/// The first choices of the board in use, one of them chosen, drawn with the
/// board's own cards. Only a picture, and as tall whatever is set, so nothing
/// below it moves.
class _BoardPicture extends StatelessWidget {
  const _BoardPicture({required this.board, required this.showsMessage});
  final Board board;
  final bool showsMessage;

  static const _height = 276.0;
  static const _messageHeight = 112.0;
  static const _spacing = 12.0;
  static const _minCardWidth = 100.0;

  @override
  Widget build(BuildContext context) {
    final palette = CareBridgePalette.of(context);
    return ExcludeSemantics(
      child: ExcludeFocus(
        child: IgnorePointer(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                context.messages.lookPreview,
                style: caregiverBodyStyle(context),
              ),
              const SizedBox(height: 8),
              Container(
                key: const Key('look-preview'),
                height: _height,
                padding: const EdgeInsets.all(_spacing),
                decoration: BoxDecoration(
                  color: palette.background,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.fromBorderSide(caregiverBorder(palette)),
                ),
                child: LayoutBuilder(
                  builder: (context, constraints) =>
                      _choices(constraints.maxWidth),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _choices(double width) {
    final fitting = (width + _spacing) ~/ (_minCardWidth + _spacing);
    final choices = board.choices
        .where((choice) => choice.isVisible)
        .take(fitting.clamp(1, 3))
        .toList();
    // A folder that says nothing is never marked as chosen.
    final chosen = choices.where((choice) => choice.isSpoken).firstOrNull;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showsMessage) ...[
          SizedBox(
            height: _messageHeight,
            child: CommunicationConfirmation(
              message: chosen == null
                  ? null
                  : BoardMessage(choice: chosen, languages: board.languages),
              language: board.languages.shown.first,
              direction: Axis.horizontal,
            ),
          ),
          const SizedBox(height: _spacing),
        ],
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (index, choice) in choices.indexed) ...[
                if (index > 0) const SizedBox(width: _spacing),
                Expanded(
                  child: CommunicationChoiceCard(
                    choice: choice,
                    languages: board.languages.shown,
                    isSelected: choice == chosen,
                    onActivate: () {},
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
