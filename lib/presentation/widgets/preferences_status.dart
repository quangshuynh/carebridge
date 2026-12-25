import 'package:flutter/widgets.dart';

import '../../application/preferences_controller.dart';
import '../messages.dart';
import 'caregiver_widgets.dart';

/// For [CaregiverScaffold.status] on a page whose settings are used at once:
/// says that one could not be saved, which nothing else would show. Null, for
/// no bar, while all of them are.
Widget? preferencesStatus(
  BuildContext context,
  PreferencesController preferences,
) => preferences.isSaved
    ? null
    : CaregiverStatus(
        key: const Key('settings-not-saved'),
        message: context.messages.settingsNotSaved,
        isProblem: true,
      );
