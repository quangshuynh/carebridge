import 'package:material_ui/material_ui.dart';

import '../../application/care_bridge.dart';
import '../../domain/preferences/preferences.dart';
import '../../l10n/app_localizations.dart';
import '../messages.dart';
import '../widgets/caregiver_widgets.dart';
import '../widgets/preferences_status.dart';
import 'touch_practice.dart';

/// How long a finger rests on a choice before it is chosen, and when the
/// same choice counts again.
class TouchScreen extends StatelessWidget {
  const TouchScreen({required this.app, super.key});
  final CareBridge app;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: app.preferences,
    builder: (context, _) {
      final messages = context.messages;
      final touch = app.preferences.preferences.touch;
      return CaregiverScaffold(
        title: messages.touchTitle,
        listKey: const Key('touch-list'),
        status: preferencesStatus(context, app.preferences),
        children: [
          CaregiverSection(
            title: messages.touchHold,
            help: messages.touchHoldHelp,
            children: [
              CaregiverOptions(
                name: 'hold-time',
                options: [
                  for (final hold in HoldTime.values)
                    CaregiverOption(
                      hold,
                      holdTimeName(messages, hold),
                      help: hold == HoldTime.none
                          ? messages.touchHoldNoneHelp
                          : null,
                    ),
                ],
                selected: touch.hold,
                onSelect: (hold) => app.preferences.updateTouch(
                  (touch) => touch.copyWith(hold: hold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 48),
          CaregiverSection(
            title: messages.touchRepeat,
            help: messages.touchRepeatHelp,
            children: [
              CaregiverOptions(
                name: 'repeat-pause',
                options: [
                  for (final pause in RepeatPause.values)
                    CaregiverOption(
                      pause,
                      _repeatPauseName(messages, pause),
                      help: pause == RepeatPause.standard
                          ? messages.touchRepeatStandardHelp
                          : null,
                    ),
                ],
                selected: touch.repeatPause,
                onSelect: (pause) => app.preferences.updateTouch(
                  (touch) => touch.copyWith(repeatPause: pause),
                ),
              ),
            ],
          ),
          const SizedBox(height: 48),
          TouchPractice(app: app),
        ],
      );
    },
  );
}

/// How something is chosen, such as "Hold for 1 second".
String holdTimeName(AppLocalizations messages, HoldTime hold) => switch (hold) {
  HoldTime.none => messages.touchHoldNone,
  HoldTime.short => messages.touchHoldShort,
  HoldTime.medium => messages.touchHoldMedium,
  HoldTime.long => messages.touchHoldLong,
  HoldTime.longest => messages.touchHoldLongest,
};

String _repeatPauseName(AppLocalizations messages, RepeatPause pause) =>
    switch (pause) {
      RepeatPause.none => messages.touchRepeatNone,
      RepeatPause.standard => messages.touchRepeatStandard,
      RepeatPause.one => messages.touchRepeatOne,
      RepeatPause.two => messages.touchRepeatTwo,
      RepeatPause.five => messages.touchRepeatFive,
    };
