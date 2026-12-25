import 'package:material_ui/material_ui.dart';

import '../../domain/board/board_language.dart';
import '../care_bridge_theme.dart';
import 'caregiver_widgets.dart';

/// Puts the keyboard on the screen away, so that it does not hide what
/// happens next. With another keyboard or a switch nothing changes: it would
/// lose its place on the page.
void closeKeyboard() {
  final focus = FocusManager.instance;
  if (focus.highlightMode == FocusHighlightMode.touch) {
    focus.primaryFocus?.unfocus();
  }
}

/// How many characters are typed in a field, and how many fit.
typedef FieldLength = ({int typed, int most});

/// A text field under its name, with help or what is wrong below it. They
/// have the width of the page and all the lines they need, so large text is
/// never cut off.
class NamedField extends StatelessWidget {
  const NamedField({
    required this.name,
    required this.field,
    this.language,
    this.length,
    this.help = '',
    this.problem,
    this.usualProblem = '',
    this.action,
    this.suggestion,
    super.key,
  });
  final String name;

  /// Said after the name by screen readers when there is a field like this
  /// one for another language.
  final BoardLanguage? language;
  final Widget field;
  final FieldLength? length;
  final String help;

  /// What is wrong with what is typed, in place of [help].
  final String? problem;

  /// The [problem] to expect. There is always room for it, so nothing below
  /// moves when it is shown or goes away.
  final String usualProblem;

  /// What can be done with what is typed, below [help].
  final Widget? action;

  /// Words to fill in, in place of [help] and [action]. They come and go
  /// while someone types further down, so they take no room of their own.
  final Widget? suggestion;

  /// A space as wide as a digit.
  static const _noDigit = '\u2007';

  @override
  Widget build(BuildContext context) {
    final body = caregiverBodyStyle(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        // A screen reader says these when it is on the field.
        ExcludeSemantics(
          child: Text.rich(
            TextSpan(
              style: body,
              children: [
                TextSpan(
                  text: name,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                if (length case (:final typed, :final most))
                  // As wide for one digit as for all of them, so typing never
                  // sends it to another line.
                  TextSpan(
                    text:
                        '  ${'$typed'.padLeft('$most'.length, _noDigit)}/$most',
                    style: const TextStyle(
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
              ],
            ),
          ),
        ),
        Semantics(
          label: [
            name,
            if (language case final language?) '(${language.ownName})',
          ].join(' '),
          hint: problem ?? _lengthLeft(context),
          child: field,
        ),
        IndexedStack(
          index: suggestion == null ? 0 : 1,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 12,
              children: [
                IndexedStack(
                  index: problem == null ? 0 : 1,
                  children: [
                    Text(help, style: body),
                    FieldProblem(problem ?? usualProblem),
                  ],
                ),
                ?action,
              ],
            ),
            ?suggestion,
          ],
        ),
      ],
    );
  }

  String? _lengthLeft(BuildContext context) => switch (length) {
    null => null,
    (:final typed, :final most) => MaterialLocalizations.of(
      context,
    ).remainingTextFieldCharacterCount(most - typed),
  };
}

/// What is wrong, right where it is, with the same sign as the message at
/// the bottom of the page.
class FieldProblem extends StatelessWidget {
  const FieldProblem(this.message, {super.key});
  final String message;

  @override
  Widget build(BuildContext context) {
    final style = caregiverBodyStyle(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        SizedBox(
          // Beside the first line, however large the text is.
          height: MediaQuery.textScalerOf(context).scale(24),
          child: Icon(Icons.error_rounded, color: style.color, size: 24),
        ),
        Expanded(
          child: Text(
            message,
            style: style.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}

/// How text fields look.
InputDecoration formFieldDecoration(
  BuildContext context, {
  bool hasProblem = false,
}) {
  final palette = CareBridgePalette.of(context);
  OutlineInputBorder border(BorderSide side) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(16),
    borderSide: side,
  );
  return InputDecoration(
    filled: true,
    fillColor: palette.surface,
    // It is beside the name instead.
    counterText: '',
    enabledBorder: border(
      hasProblem
          ? BorderSide(color: palette.outline, width: 4)
          : caregiverBorder(palette),
    ),
    focusedBorder: border(BorderSide(color: palette.focus, width: 4)),
  );
}
