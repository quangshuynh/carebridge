import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/settings_code.dart';
import '../care_bridge_theme.dart';
import '../messages.dart';
import '../widgets/caregiver_widgets.dart';
import '../widgets/fitted_text.dart';
import '../widgets/focus_ring.dart';

/// A page with large digit keys to enter a code, which a hardware keyboard
/// can do too. Everything has its own fixed place: nothing scrolls, and no
/// message moves a key.
class CodePadPage extends StatefulWidget {
  const CodePadPage({
    required this.prompt,
    required this.leaveIcon,
    required this.leaveLabel,
    required this.onEntered,
    this.onForgotten,
    super.key,
  });

  /// What to enter.
  final String prompt;

  /// The button that closes the page without a code.
  final IconData leaveIcon;
  final String leaveLabel;

  /// Called with every complete code. Resolves to what is wrong with it,
  /// shown until the next digit, or to null.
  final Future<String?> Function(String digits) onEntered;

  /// Null where there is no code to forget.
  final VoidCallback? onForgotten;

  @override
  State<CodePadPage> createState() => _CodePadPageState();
}

class _CodePadPageState extends State<CodePadPage> {
  static final _digit = RegExp(r'^[0-9]$');

  String _digits = '';
  String? _problem;
  bool _isChecking = false;

  /// Whether a key was pressed since the words last changed. A screen reader
  /// announces either the words or how many digits there are, not both.
  bool _isEntering = false;

  void _enter(String digits) => setState(() {
    _digits = digits;
    _problem = null;
    _isEntering = true;
  });

  Future<void> _add(String digit) async {
    if (_isChecking) return;
    _enter('$_digits$digit');
    if (_digits.length < SettingsCode.length) return;
    _isChecking = true;
    final problem = await widget.onEntered(_digits);
    // A page that is closing keeps its digits.
    if (!mounted || ModalRoute.isCurrentOf(context) == false) return;
    setState(() {
      _isChecking = false;
      _digits = '';
      _problem = problem;
      _isEntering = false;
    });
  }

  void _delete() {
    if (_isChecking || _digits.isEmpty) return;
    _enter(_digits.substring(0, _digits.length - 1));
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    // Only the press itself: a key that is held down counts once.
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    if (event.logicalKey == LogicalKeyboardKey.backspace) {
      _delete();
    } else if (event.character case final typed? when _digit.hasMatch(typed)) {
      _add(typed);
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) => MediaQuery.withClampedTextScaling(
    maxScaleFactor: 2,
    child: Focus(
      autofocus: true,
      skipTraversal: true,
      onKeyEvent: _onKey,
      child: Scaffold(
        body: SafeArea(
          minimum: const EdgeInsets.all(8),
          child: LayoutBuilder(
            builder: (context, constraints) => _CodePadLayout(
              area: constraints.biggest,
              words: _words(),
              pad: _pad,
            ),
          ),
        ),
      ),
    ),
  );

  Widget _words() {
    final palette = CareBridgePalette.of(context);
    final title = caregiverTitleStyle(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 64,
          child: _PadKey(
            key: const Key('code-leave'),
            onPressed: () => Navigator.of(context).maybePop(),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(widget.leaveIcon, size: 32),
                  const SizedBox(width: 12),
                  Flexible(
                    child: FittedText(
                      widget.leaveLabel,
                      style: title,
                      maxLines: 1,
                      minFontSize: 18,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: Center(
            child: Semantics(
              container: true,
              header: true,
              namesRoute: true,
              liveRegion: !_isEntering,
              child: FittedText(
                _problem ?? widget.prompt,
                key: const Key('code-words'),
                style: title,
                maxLines: 4,
                minFontSize: 18,
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Semantics(
          key: const Key('code-dots'),
          container: true,
          liveRegion: _isEntering,
          label: context.messages.codeDigits(
            _digits.length,
            SettingsCode.length,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < SettingsCode.length; i++)
                Container(
                  width: 24,
                  height: 24,
                  margin: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(
                    color: i < _digits.length ? palette.ink : palette.surface,
                    shape: BoxShape.circle,
                    border: Border.all(color: palette.ink, width: 3),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _pad(double spacing) {
    final keys = [
      for (var digit = 1; digit <= 9; digit++) _digitKey('$digit'),
      if (widget.onForgotten case final onForgotten?)
        _PadKey(
          key: const Key('code-forgotten'),
          onPressed: onForgotten,
          child: FittedText(
            context.messages.codeForgotten,
            style: caregiverBodyStyle(context)
                .copyWith(fontWeight: FontWeight.w700),
            maxLines: 3,
            minFontSize: 18,
          ),
        )
      else
        const SizedBox.shrink(),
      _digitKey('0'),
      _PadKey(
        key: const Key('code-delete'),
        onPressed: _delete,
        child: Icon(
          Icons.backspace_outlined,
          size: 36,
          semanticLabel: context.messages.codeDeleteDigit,
        ),
      ),
    ];
    return Column(
      children: [
        for (var row = 0; row < 4; row++) ...[
          if (row > 0) SizedBox(height: spacing),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var column = 0; column < 3; column++) ...[
                  if (column > 0) SizedBox(width: spacing),
                  Expanded(child: keys[row * 3 + column]),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _digitKey(String digit) => _PadKey(
    key: Key('code-key-$digit'),
    onPressed: () => _add(digit),
    child: Text(
      digit,
      textScaler: TextScaler.noScaling,
      style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w800),
    ),
  );
}

/// The words above the keys, or beside them when the screen is wider than it
/// is high.
class _CodePadLayout extends StatelessWidget {
  const _CodePadLayout({
    required this.area,
    required this.words,
    required this.pad,
  });
  final Size area;
  final Widget words;
  final Widget Function(double spacing) pad;

  static const _smallestKey = 72.0;
  static const _largestKey = 112.0;
  static const _spacing = 8.0;

  /// What the words need above the keys. Leaves room for the smallest keys on
  /// a phone 568 points high, between its status and navigation bars.
  static const _wordsHeight = 196.0;

  @override
  Widget build(BuildContext context) {
    final isWide = area.width > area.height;
    final height = math.min(
      isWide ? area.height : area.height - _wordsHeight,
      4 * _largestKey + 3 * _spacing,
    );
    // Keys stay large on a small phone that is held sideways.
    final spacing = ((height - 4 * _smallestKey) / 3).clamp(4.0, _spacing);
    final keys = SizedBox(
      width: math.min(
        isWide ? area.width / 2 : area.width,
        3 * _largestKey + 2 * spacing,
      ),
      height: height,
      child: pad(spacing),
    );
    // Each part is read, and gone through with a keyboard, as a whole.
    Widget part(Widget child) => FocusTraversalGroup(
      child: Semantics(container: true, explicitChildNodes: true, child: child),
    );
    return Center(
      child: isWide
          ? Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(
                  child: SizedBox(
                    width: 480,
                    height: height,
                    child: part(words),
                  ),
                ),
                const SizedBox(width: 16),
                part(keys),
              ],
            )
          : ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480, maxHeight: 900),
              child: Column(
                children: [
                  Expanded(child: part(words)),
                  const SizedBox(height: 16),
                  part(keys),
                ],
              ),
            ),
    );
  }
}

class _PadKey extends StatelessWidget {
  const _PadKey({required this.onPressed, required this.child, super.key});
  final VoidCallback onPressed;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final palette = CareBridgePalette.of(context);
    return FocusRing(
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          minimumSize: Size.zero,
          padding: const EdgeInsets.all(4),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          backgroundColor: palette.surface,
          foregroundColor: palette.ink,
          side: caregiverBorder(palette),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
        ),
        onPressed: onPressed,
        child: child,
      ),
    );
  }
}
