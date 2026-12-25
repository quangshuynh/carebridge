import 'package:material_ui/material_ui.dart';

/// A page for caregiver screens that appears at once, with no transition,
/// when the device asks to reduce motion.
Route<T> caregiverRoute<T>(BuildContext context, WidgetBuilder builder) {
  if (MediaQuery.disableAnimationsOf(context)) {
    return PageRouteBuilder<T>(
      transitionDuration: Duration.zero,
      reverseTransitionDuration: Duration.zero,
      pageBuilder: (context, _, _) => builder(context),
    );
  }
  return MaterialPageRoute<T>(builder: builder);
}

/// Closes the page of [context] with [result], once what it did is saved. A
/// question in front of it needs no answer any more and closes with it.
///
/// Saving can take a moment, and someone may have gone back meanwhile. Then
/// this does nothing, rather than close the page before it too.
void closePage<T>(BuildContext context, [T? result]) {
  final page = ModalRoute.of(context);
  if (page == null || !page.isActive) return;
  Navigator.of(context)
    ..popUntil((route) => route == page)
    ..pop(result);
}

/// The dialog animation to use, none when the device reduces motion.
AnimationStyle? caregiverDialogAnimation(BuildContext context) =>
    MediaQuery.disableAnimationsOf(context) ? AnimationStyle.noAnimation : null;
