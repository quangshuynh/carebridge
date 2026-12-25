import 'package:flutter/widgets.dart';

import '../domain/preferences/preferences.dart';

/// The caregiver's preferences, for the widgets below it that look or
/// respond differently because of them.
class PreferencesScope extends InheritedWidget {
  const PreferencesScope({
    required this.preferences,
    required super.child,
    super.key,
  });
  final Preferences preferences;

  static Preferences of(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<PreferencesScope>()
          ?.preferences ??
      Preferences.standard;

  @override
  bool updateShouldNotify(PreferencesScope oldWidget) =>
      preferences != oldWidget.preferences;
}
