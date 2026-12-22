import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../care_bridge_theme.dart';

/// How loud a voice is: the louder, the more dots become bars. When the
/// device asks for less motion, the loudest so far is shown instead.
class VoiceLevel extends StatefulWidget {
  const VoiceLevel({required this.level, super.key});

  /// From 0 for silence to 1.
  final Stream<double> level;

  static const bars = 12;
  static const size = Size(bars * 12 - 4, 32);

  @override
  State<VoiceLevel> createState() => _VoiceLevelState();
}

class _VoiceLevelState extends State<VoiceLevel> {
  late final StreamSubscription<double> _levels;
  int _loud = 0;

  @override
  void initState() {
    super.initState();
    _levels = widget.level.listen(_show);
  }

  void _show(double level) {
    final loud = (level * VoiceLevel.bars).round();
    final shown = MediaQuery.disableAnimationsOf(context)
        ? math.max(_loud, loud)
        : loud;
    if (shown != _loud) setState(() => _loud = shown);
  }

  @override
  void dispose() {
    unawaited(_levels.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = CareBridgePalette.of(context);
    return ExcludeSemantics(
      child: SizedBox.fromSize(
        size: VoiceLevel.size,
        child: Row(
          spacing: 4,
          children: [
            for (var bar = 0; bar < VoiceLevel.bars; bar++)
              Container(
                width: 8,
                height: bar < _loud ? VoiceLevel.size.height : 8,
                decoration: BoxDecoration(
                  color: bar < _loud ? palette.selectedSurface : null,
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: palette.outline, width: 2),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
