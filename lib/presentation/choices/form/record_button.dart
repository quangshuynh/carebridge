import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../domain/preferences/preferences.dart';
import '../../messages.dart';
import '../../widgets/caregiver_widgets.dart';

/// Starts and ends a recording in one place. It is always as large as its
/// longest words need, so a finger resting on it stays on it.
class RecordButton extends StatefulWidget {
  const RecordButton({
    required this.name,
    required this.isRecording,
    required this.hasRecording,
    required this.onPressed,
    super.key,
  });

  /// Its key.
  final String name;
  final bool isRecording;
  final bool hasRecording;

  /// Null while there is nothing to record.
  final VoidCallback? onPressed;

  @override
  State<RecordButton> createState() => _RecordButtonState();
}

class _RecordButtonState extends State<RecordButton> {
  Timer? _justChanged;

  @override
  void didUpdateWidget(RecordButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isRecording == widget.isRecording) return;
    _justChanged?.cancel();
    _justChanged = Timer(RepeatPause.standard.duration, () {});
  }

  @override
  void dispose() {
    _justChanged?.cancel();
    super.dispose();
  }

  /// A press right after the button changed was meant for what it said
  /// before: a second tap would end a recording at once, or begin another.
  void _press() {
    if (_justChanged?.isActive ?? false) return;
    widget.onPressed!();
  }

  @override
  Widget build(BuildContext context) {
    final messages = context.messages;
    final start = widget.hasRecording
        ? messages.recordingAgain
        : messages.recordingStart;
    return Stack(
      children: [
        for (final label in [
          messages.recordingStart,
          messages.previewStop,
          messages.recordingAgain,
        ])
          Visibility(
            visible: false,
            maintainState: true,
            maintainAnimation: true,
            maintainSize: true,
            child: CaregiverButton(
              icon: Icons.mic_rounded,
              label: label,
              onPressed: null,
            ),
          ),
        Positioned.fill(
          child: CaregiverButton(
            key: Key(widget.name),
            icon: widget.isRecording ? Icons.stop_rounded : Icons.mic_rounded,
            label: widget.isRecording ? messages.previewStop : start,
            onPressed: widget.onPressed == null ? null : _press,
          ),
        ),
      ],
    );
  }
}
