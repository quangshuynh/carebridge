import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../domain/preferences/preferences.dart';
import '../care_bridge_theme.dart';
import '../caregiver_route.dart';
import '../messages.dart';
import 'fitted_text.dart';
import 'focus_ring.dart';
import 'still_scroll_behavior.dart';

/// Heading-sized text for caregiver screens, larger on tablets.
TextStyle caregiverTitleStyle(BuildContext context) {
  final isTablet = MediaQuery.sizeOf(context).shortestSide >= 600;
  return caregiverLabelStyle(
    context,
    fontSize: isTablet ? 28 : 24,
    fontWeight: FontWeight.w800,
  ).copyWith(color: CareBridgePalette.of(context).ink);
}

/// The words on a button. They name their font, because a button does not
/// take the one around it, and a phone's own font can be another one.
TextStyle caregiverLabelStyle(
  BuildContext context, {
  required double fontSize,
  FontWeight fontWeight = FontWeight.w700,
}) => TextStyle(
  fontFamily: Theme.of(context).textTheme.bodyMedium?.fontFamily,
  fontSize: fontSize,
  fontWeight: fontWeight,
);

TextStyle caregiverBodyStyle(BuildContext context) =>
    TextStyle(color: CareBridgePalette.of(context).ink, fontSize: 18);

/// The border around caregiver controls.
BorderSide caregiverBorder(CareBridgePalette palette) =>
    BorderSide(color: palette.outline, width: palette.isHighContrast ? 3 : 2);

/// Whether a title beside [taken] points of edges and icons has less room
/// than its longer words need. It then goes above the icons instead.
bool _isCramped(BuildContext context, {required double taken}) =>
    MediaQuery.sizeOf(context).width - taken <
    MediaQuery.textScalerOf(context).scale(132);

/// Words on as many lines as they need, smaller only where one of them would
/// otherwise be split or cut off, as large text would be on a narrow screen.
class _WholeWords extends StatelessWidget {
  const _WholeWords(
    this.text, {
    this.style = const TextStyle(),
    this.textAlign = TextAlign.start,
  });
  final String text;
  final TextAlign textAlign;

  /// Added to the style around it.
  final TextStyle style;

  @override
  Widget build(BuildContext context) => FittedText(
    text,
    maxLines: 100,
    minFontSize: 18,
    textAlign: textAlign,
    style: style,
  );
}

/// A full-width button at least 72 points tall. [filled] marks the main
/// action of a screen.
class CaregiverButton extends StatelessWidget {
  const CaregiverButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.filled = false,
    super.key,
  });
  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final palette = CareBridgePalette.of(context);
    final textStyle = caregiverTitleStyle(context);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(20),
    );
    const padding = EdgeInsets.symmetric(horizontal: 20, vertical: 12);
    return FocusRing(
      child: filled
          ? FilledButton.icon(
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(72),
                padding: padding,
                backgroundColor: palette.selectedSurface,
                foregroundColor: palette.onSelectedSurface,
                textStyle: textStyle,
                shape: shape,
              ),
              onPressed: onPressed,
              icon: Icon(icon, size: 32),
              label: _WholeWords(label),
            )
          : OutlinedButton(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(72),
                padding: padding,
                backgroundColor: palette.surface,
                foregroundColor: palette.ink,
                textStyle: textStyle,
                side: caregiverBorder(palette),
                shape: shape,
              ),
              onPressed: onPressed,
              // The words start where those of a CaregiverLink do.
              child: Row(
                children: [
                  Icon(icon, size: 36),
                  const SizedBox(width: 16),
                  Expanded(child: _WholeWords(label)),
                ],
              ),
            ),
    );
  }
}

/// A button as wide as its words, 56 points tall, for a lesser action beside
/// what it is about.
class CaregiverSmallButton extends StatelessWidget {
  const CaregiverSmallButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.staysOnOneLine = false,
    super.key,
  });
  final IconData icon;
  final String label;
  final VoidCallback? onPressed;

  /// Whether the words shrink, rather than wrap, where they lack room.
  final bool staysOnOneLine;

  @override
  Widget build(BuildContext context) {
    final palette = CareBridgePalette.of(context);
    return FocusRing(
      radius: 16,
      child: OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(56, 56),
          padding: EdgeInsets.symmetric(
            horizontal: staysOnOneLine ? 8 : 16,
            vertical: 8,
          ),
          backgroundColor: palette.surface,
          foregroundColor: palette.ink,
          textStyle: caregiverLabelStyle(context, fontSize: 20),
          side: caregiverBorder(palette),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        onPressed: onPressed,
        icon: Icon(icon, size: 28),
        label: staysOnOneLine
            ? FittedText(label, maxLines: 1, style: const TextStyle())
            : Text(label),
      ),
    );
  }
}

/// Opens another caregiver page. [value] says how what is on it is set now.
class CaregiverLink extends StatelessWidget {
  const CaregiverLink({
    required this.icon,
    required this.title,
    required this.onPressed,
    this.value,
    super.key,
  });
  final IconData icon;
  final String title;
  final String? value;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = CareBridgePalette.of(context);
    final start = Icon(icon, size: 36);
    const end = Icon(Icons.chevron_right_rounded, size: 32);
    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _WholeWords(title, style: caregiverTitleStyle(context)),
        if (value case final value?)
          _WholeWords(value, style: caregiverBodyStyle(context)),
      ],
    );
    return FocusRing(
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(72),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          backgroundColor: palette.surface,
          foregroundColor: palette.ink,
          side: caregiverBorder(palette),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
        ),
        onPressed: onPressed,
        child: _isCramped(context, taken: 164)
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [start, const Spacer(), end]),
                  const SizedBox(height: 8),
                  words,
                ],
              )
            : Row(
                children: [
                  start,
                  const SizedBox(width: 16),
                  Expanded(child: words),
                  const SizedBox(width: 8),
                  end,
                ],
              ),
      ),
    );
  }
}

/// Settings that belong together, under a heading.
class CaregiverSection extends StatelessWidget {
  const CaregiverSection({
    required this.title,
    required this.children,
    this.help,
    super.key,
  });
  final String title;

  /// What they do, in plain words.
  final String? help;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Semantics(
        container: true,
        header: true,
        child: _WholeWords(title, style: caregiverTitleStyle(context)),
      ),
      if (help case final help?) ...[
        const SizedBox(height: 8),
        _WholeWords(help, style: caregiverBodyStyle(context)),
      ],
      const SizedBox(height: 16),
      for (final (index, child) in children.indexed) ...[
        if (index > 0) const SizedBox(height: 12),
        child,
      ],
    ],
  );
}

/// Something that is on or off. Its keys are `<name>-switch` and
/// `<name>-state`.
class CaregiverSwitch extends StatelessWidget {
  const CaregiverSwitch({
    required this.name,
    required this.icon,
    required this.title,
    required this.value,
    required this.onChanged,
    this.help,
    super.key,
  });
  final String name;
  final IconData icon;
  final String title;
  final bool value;

  /// Null when it cannot be changed now.
  final ValueChanged<bool>? onChanged;
  final String? help;

  @override
  Widget build(BuildContext context) {
    final palette = CareBridgePalette.of(context);
    final isCramped = _isCramped(context, taken: 213);
    // A word as well as the switch position, so the state never depends on
    // color. Screen readers already announce it.
    final state = ExcludeSemantics(
      child: Text(
        value ? context.messages.stateOn : context.messages.stateOff,
        key: Key('$name-state'),
        style: TextStyle(
          color: palette.ink,
          fontSize: 20,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
    final titleText = _WholeWords(title, style: caregiverTitleStyle(context));
    final helpText = switch (help) {
      null => null,
      final help => _WholeWords(help, style: caregiverBodyStyle(context)),
    };
    final tile = SwitchListTile(
      key: Key('$name-switch'),
      value: value,
      onChanged: onChanged,
      minTileHeight: 88,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      secondary: Icon(icon, color: palette.ink, size: 40),
      title: isCramped ? state : titleText,
      subtitle: isCramped
          ? null
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [state, ?helpText],
            ),
      thumbIcon: WidgetStateProperty.resolveWith(
        (states) => Icon(
          states.contains(WidgetState.selected)
              ? Icons.check_rounded
              : Icons.close_rounded,
        ),
      ),
    );
    return FocusRing(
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
        child: isCramped
            ? MergeSemantics(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    InkWell(
                      canRequestFocus: false,
                      excludeFromSemantics: true,
                      onTap: switch (onChanged) {
                        null => null,
                        final change => () => change(!value),
                      },
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [titleText, ?helpText],
                        ),
                      ),
                    ),
                    tile,
                  ],
                ),
              )
            : tile,
      ),
    );
  }
}

/// One of the values in [CaregiverOptions].
@immutable
class CaregiverOption<T> {
  const CaregiverOption(
    this.value,
    this.label, {
    this.help,
    this.id,
    this.pictures,
  });
  final T value;
  final String label;
  final String? help;

  /// Names the option in its key. A [SavedOption] is named by its own id.
  final String? id;

  /// Below the words, for the eye only.
  final Widget? pictures;
}

/// One of a few values, all in view. The current one is marked by its fill
/// and a filled circle; nothing changes size when another is picked. An
/// option's key is `<name>-<id>`.
class CaregiverOptions<T> extends StatelessWidget {
  const CaregiverOptions({
    required this.name,
    required this.options,
    required this.selected,
    required this.onSelect,
    super.key,
  });
  final String name;
  final List<CaregiverOption<T>> options;
  final T selected;

  /// Null when it cannot be changed now.
  final ValueChanged<T>? onSelect;

  @override
  Widget build(BuildContext context) {
    final isList = options.any((option) => option.help != null);
    final buttons = [
      for (final option in options)
        _OptionButton(
          key: Key('$name-${_idOf(option)}'),
          option: option,
          isSelected: option.value == selected,
          isWide: isList,
          onSelect: switch (onSelect) {
            null => null,
            final select => () => select(option.value),
          },
        ),
    ];
    return Opacity(
      opacity: onSelect == null ? 0.5 : 1,
      child: isList
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (index, button) in buttons.indexed) ...[
                  if (index > 0) const SizedBox(height: 8),
                  button,
                ],
              ],
            )
          : Wrap(spacing: 8, runSpacing: 8, children: buttons),
    );
  }

  String _idOf(CaregiverOption<T> option) =>
      option.id ??
      switch (option.value) {
        final SavedOption saved => saved.id,
        final value => '$value',
      };
}

class _OptionButton extends StatelessWidget {
  const _OptionButton({
    required this.option,
    required this.isSelected,
    required this.isWide,
    required this.onSelect,
    super.key,
  });
  final CaregiverOption<Object?> option;
  final bool isSelected;
  final bool isWide;
  final VoidCallback? onSelect;

  @override
  Widget build(BuildContext context) {
    final palette = CareBridgePalette.of(context);
    final ink = isSelected ? palette.onSelectedSurface : palette.ink;
    final words = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _WholeWords(
          option.label,
          style: TextStyle(
            color: ink,
            fontSize: 20,
            fontWeight: FontWeight.w700,
          ),
        ),
        if (option.help case final help?)
          _WholeWords(
            help,
            style: caregiverBodyStyle(context).copyWith(color: ink),
          ),
        if (option.pictures case final pictures?) ...[
          const SizedBox(height: 8),
          pictures,
        ],
      ],
    );
    return Semantics(
      button: true,
      enabled: onSelect != null,
      selected: isSelected,
      inMutuallyExclusiveGroup: true,
      label: [option.label, ?option.help].join('. '),
      onTap: onSelect,
      excludeSemantics: true,
      child: FocusRing(
        radius: 16,
        child: Material(
          color: isSelected ? palette.selectedSurface : palette.surface,
          animationDuration: Duration.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: caregiverBorder(palette),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onSelect,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 64),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                child: Row(
                  mainAxisSize: isWide ? MainAxisSize.max : MainAxisSize.min,
                  children: [
                    Icon(
                      isSelected
                          ? Icons.radio_button_checked_rounded
                          : Icons.radio_button_unchecked_rounded,
                      color: ink,
                      size: 28,
                    ),
                    const SizedBox(width: 12),
                    Flexible(child: words),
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

/// A message announced by screen readers when it appears or changes.
class CaregiverStatus extends StatelessWidget {
  const CaregiverStatus({
    required this.message,
    required this.isProblem,
    this.isNews = true,
    this.inTurnWith = const [],
    super.key,
  });
  final String message;
  final bool isProblem;

  /// Whether [message] tells what was just done. It then has a sign, and
  /// screen readers read it aloud when it changes.
  final bool isNews;

  /// Messages that are shown here at other times. It is as tall as the
  /// tallest of them needs, so nothing around it moves when they change.
  final List<String> inTurnWith;

  static const _signSize = 32.0;
  static const _signGap = 12.0;

  static double _height(
    BuildContext context,
    String message,
    TextStyle style,
    double width,
  ) {
    final painter = TextPainter(
      text: TextSpan(
        text: message,
        style: DefaultTextStyle.of(context).style.merge(style),
      ),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout(maxWidth: width);
    final height = painter.height;
    painter.dispose();
    return height;
  }

  @override
  Widget build(BuildContext context) {
    final palette = CareBridgePalette.of(context);
    final style = TextStyle(
      color: palette.ink,
      fontSize: 20,
      fontWeight: FontWeight.w700,
    );
    final words = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: _signGap,
      children: [
        if (isNews)
          Icon(
            isProblem ? Icons.error_rounded : Icons.check_circle_rounded,
            color: palette.ink,
            size: _signSize,
          ),
        Expanded(
          child: _WholeWords(
            message,
            style: isNews ? style : style.copyWith(fontWeight: FontWeight.w400),
          ),
        ),
      ],
    );
    return Semantics(
      container: true,
      liveRegion: isNews,
      label: message,
      child: ExcludeSemantics(
        child: inTurnWith.isEmpty
            ? words
            : LayoutBuilder(
                builder: (context, constraints) => ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: [
                      _signSize,
                      for (final other in inTurnWith)
                        _height(
                          context,
                          other,
                          style,
                          math.max(
                            0,
                            constraints.maxWidth - _signSize - _signGap,
                          ),
                        ),
                    ].reduce(math.max),
                  ),
                  child: words,
                ),
              ),
      ),
    );
  }
}

/// Asks before something is replaced or deleted. Resolves to true only when
/// the caregiver picks [confirmLabel]; dismissing keeps everything as it is.
Future<bool> confirmCaregiverAction(
  BuildContext context, {
  required Key dialogKey,
  required String title,
  required String message,
  required String cancelLabel,
  required String confirmLabel,
  required Key cancelKey,
  required Key confirmKey,
}) => askCaregiver(
  context,
  (context) => CaregiverQuestion(
    dialogKey: dialogKey,
    title: title,
    cancelLabel: cancelLabel,
    confirmLabel: confirmLabel,
    cancelKey: cancelKey,
    confirmKey: confirmKey,
    children: [CaregiverQuestionText(message)],
  ),
);

/// Shows a [CaregiverQuestion]. False when it is dismissed.
Future<bool> askCaregiver(BuildContext context, WidgetBuilder question) async =>
    await showDialog<bool>(
      context: context,
      animationStyle: caregiverDialogAnimation(context),
      builder: question,
    ) ??
    false;

/// A dialog that says what would happen in [children] and asks whether it
/// should. The safe answer comes first.
class CaregiverQuestion extends StatelessWidget {
  const CaregiverQuestion({
    required this.dialogKey,
    required this.title,
    required this.children,
    required this.cancelLabel,
    required this.confirmLabel,
    required this.cancelKey,
    required this.confirmKey,
    super.key,
  });
  final Key dialogKey;
  final String title;
  final List<Widget> children;
  final String cancelLabel;
  final String confirmLabel;
  final Key cancelKey;
  final Key confirmKey;

  @override
  Widget build(BuildContext context) {
    final palette = CareBridgePalette.of(context);
    final titleStyle = caregiverTitleStyle(context);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(20),
    );
    const buttonSize = Size.fromHeight(72);
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 2,
      child: AlertDialog(
        key: dialogKey,
        scrollable: true,
        // On a phone it needs all the width there is, for whole words in large
        // text and to show both answers at once.
        insetPadding: EdgeInsets.symmetric(
          horizontal: MediaQuery.sizeOf(context).width < 600 ? 16 : 40,
          vertical: 24,
        ),
        // A width of its own, so that a long name in the title is made
        // smaller rather than split.
        constraints: const BoxConstraints.tightFor(width: 560),
        backgroundColor: palette.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: caregiverBorder(palette),
        ),
        title: _WholeWords(title, style: titleStyle),
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            ...children,
            const SizedBox(height: 24),
            FocusRing(
              child: OutlinedButton(
                key: cancelKey,
                style: OutlinedButton.styleFrom(
                  minimumSize: buttonSize,
                  foregroundColor: palette.ink,
                  backgroundColor: palette.surface,
                  textStyle: titleStyle,
                  side: caregiverBorder(palette),
                  shape: shape,
                ),
                onPressed: () => Navigator.of(context).pop(false),
                child: _WholeWords(cancelLabel, textAlign: TextAlign.center),
              ),
            ),
            const SizedBox(height: 16),
            FocusRing(
              child: FilledButton(
                key: confirmKey,
                style: FilledButton.styleFrom(
                  minimumSize: buttonSize,
                  backgroundColor: palette.selectedSurface,
                  foregroundColor: palette.onSelectedSurface,
                  textStyle: titleStyle,
                  shape: shape,
                ),
                onPressed: () => Navigator.of(context).pop(true),
                child: _WholeWords(confirmLabel, textAlign: TextAlign.center),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One thing a [CaregiverQuestion] says.
class CaregiverQuestionText extends StatelessWidget {
  const CaregiverQuestionText(this.text, {this.isBold = false, super.key});
  final String text;
  final bool isBold;

  @override
  Widget build(BuildContext context) => _WholeWords(
    text,
    style: TextStyle(
      color: CareBridgePalette.of(context).ink,
      fontSize: 20,
      fontWeight: isBold ? FontWeight.w800 : FontWeight.w400,
    ),
  );
}

/// A caregiver screen: clamped text scaling, a large title, a centered,
/// width-limited list that scrolls, and an optional [status] fixed below
/// it. The status is always on screen, so it is seen and announced however
/// far the list is scrolled, and it appearing never moves the list. It takes
/// at most half the screen.
///
/// The whole list is always there: a keyboard or a switch could not go on to
/// what is yet to be made, such as a button after a long text.
class CaregiverScaffold extends StatelessWidget {
  const CaregiverScaffold({
    required this.title,
    required this.children,
    this.listKey,
    this.status,
    this.action,
    super.key,
  });
  final String title;
  final List<Widget> children;
  final Key? listKey;
  final Widget? status;

  /// At the end of the title bar.
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final palette = CareBridgePalette.of(context);
    final screen = MediaQuery.sizeOf(context);
    final isTablet = screen.shortestSide >= 600;
    // Text here starts at 18 to 28 logical pixels, so the system text size
    // is honored up to twice that, as in settings.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 2,
      child: Builder(
        builder: (context) => Scaffold(
          appBar: AppBar(
            toolbarHeight: 72,
            backgroundColor: palette.background,
            foregroundColor: palette.ink,
            leadingWidth: 72,
            leading: ModalRoute.canPopOf(context) ?? false
                ? const Padding(
                    padding: EdgeInsets.all(8),
                    child: FocusRing(radius: 28, child: BackButton()),
                  )
                : null,
            titleSpacing: 4,
            // Two lines, smaller if need be, rather than a title cut off.
            title: DefaultTextStyle.merge(
              softWrap: true,
              child: Padding(
                padding: const EdgeInsetsDirectional.only(end: 16),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 68),
                  child: FittedText(
                    title,
                    minFontSize: 18,
                    textAlign: TextAlign.start,
                    style: caregiverTitleStyle(context).copyWith(height: 1.15),
                  ),
                ),
              ),
            ),
            actions: [?action],
            actionsPadding: const EdgeInsets.only(right: 12),
          ),
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: ScrollConfiguration(
                  behavior: const StillScrollBehavior(),
                  child: ListView(
                    key: listKey,
                    padding: EdgeInsets.all(isTablet ? 24 : 16),
                    scrollCacheExtent: const .viewport(1000),
                    children: children,
                  ),
                ),
              ),
            ),
          ),
          bottomNavigationBar: switch (status) {
            final status? => DecoratedBox(
              decoration: BoxDecoration(
                color: palette.surface,
                border: Border(
                  top: BorderSide(
                    color: palette.outline,
                    width: palette.isHighContrast ? 3 : 2,
                  ),
                ),
              ),
              child: SafeArea(
                top: false,
                child: Center(
                  heightFactor: 1,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: 720,
                      maxHeight: screen.height / 2,
                    ),
                    child: Container(
                      width: double.infinity,
                      padding: EdgeInsets.all(isTablet ? 24 : 16),
                      // On a short screen it grows no more than the title,
                      // so a long message leaves room for the list.
                      child: MediaQuery.withClampedTextScaling(
                        maxScaleFactor: isTablet || screen.height >= 800
                            ? 2
                            : 1.34,
                        child: status,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            null => null,
          },
        ),
      ),
    );
  }
}

/// Leaves every caregiver screen and shows the board again.
void goBackToBoard(BuildContext context) =>
    Navigator.of(context).popUntil((route) => route.isFirst);
