import 'package:material_ui/material_ui.dart';

import '../care_bridge_theme.dart';
import '../widgets/caregiver_widgets.dart';
import '../widgets/fitted_text.dart';
import '../widgets/focus_ring.dart';

/// A large button with a picture beside its words, or above them where large
/// text needs the whole width.
class PictureRow extends StatelessWidget {
  const PictureRow({
    required this.picture,
    required this.title,
    required this.semanticLabel,
    required this.onPressed,
    this.details = const [],
    this.trailing,
    this.isChecked,
    this.semanticValue,
    this.semanticHint,
    super.key,
  });

  /// The width and height of [picture].
  static const pictureSize = 72.0;

  final Widget picture;
  final String title;

  /// Below the title.
  final List<Widget> details;
  final IconData? trailing;

  /// For a row that is checked or not. Null for one that does something else.
  final bool? isChecked;

  /// What screen readers hear instead of everything shown.
  final String semanticLabel;
  final String? semanticValue;
  final String? semanticHint;

  /// Null when it cannot be pressed now.
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = CareBridgePalette.of(context);
    final end = switch (trailing) {
      null => null,
      final trailing => Icon(trailing, color: palette.ink, size: 36),
    };
    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Smaller only where a word would otherwise be split.
        FittedText(
          title,
          maxLines: 6,
          minFontSize: 18,
          textAlign: TextAlign.start,
          style: caregiverTitleStyle(context),
        ),
        ...details,
      ],
    );
    // What is left beside the picture, and what longer words need.
    final isCramped =
        MediaQuery.sizeOf(context).width - 188 <
        MediaQuery.textScalerOf(context).scale(132);
    return Semantics(
      button: true,
      enabled: onPressed != null,
      checked: isChecked,
      label: semanticLabel,
      value: semanticValue,
      onTapHint: semanticHint,
      onTap: onPressed,
      excludeSemantics: true,
      child: FocusRing(
        child: Material(
          color: palette.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(
              color: palette.isHighContrast
                  ? palette.outline
                  : palette.idleBorder,
              width: palette.idleBorderWidth,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onPressed,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 96),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: isCramped
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(children: [picture, const Spacer(), ?end]),
                          const SizedBox(height: 8),
                          words,
                        ],
                      )
                    : Row(
                        children: [
                          picture,
                          const SizedBox(width: 16),
                          Expanded(child: words),
                          ?end,
                        ],
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Something worth noticing about what a [PictureRow] shows, after an icon.
class PictureRowNote extends StatelessWidget {
  const PictureRowNote({required this.icon, required this.text, super.key});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 4),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          icon,
          color: CareBridgePalette.of(context).ink,
          size: 24,
          applyTextScaling: true,
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            style: caregiverBodyStyle(context)
                .copyWith(fontWeight: FontWeight.w800),
          ),
        ),
      ],
    ),
  );
}
