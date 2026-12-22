import 'package:flutter/widgets.dart';

import '../../messages.dart';
import '../../widgets/caregiver_widgets.dart';

/// Asks whether to go back to the device's voice, which removes the
/// recording of [phrase].
Future<bool> confirmRemovingRecording(BuildContext context, String phrase) {
  final messages = context.messages;
  return confirmCaregiverAction(
    context,
    dialogKey: const Key('recording-remove-confirmation'),
    title: messages.recordingRemoveTitle,
    message: messages.recordingRemoveBody(phrase),
    cancelLabel: messages.recordingRemoveCancel,
    confirmLabel: messages.recordingRemoveConfirm,
    cancelKey: const Key('recording-remove-cancel'),
    confirmKey: const Key('recording-remove-confirm'),
  );
}

/// Asks whether to leave without saving what was changed.
Future<bool> confirmDiscardingChanges(BuildContext context) {
  final messages = context.messages;
  return confirmCaregiverAction(
    context,
    dialogKey: const Key('discard-confirmation'),
    title: messages.discardTitle,
    message: messages.discardBody,
    cancelLabel: messages.discardCancel,
    confirmLabel: messages.discardConfirm,
    cancelKey: const Key('discard-cancel'),
    confirmKey: const Key('discard-confirm'),
  );
}
