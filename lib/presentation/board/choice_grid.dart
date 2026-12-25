import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/board/board_choice.dart';
import '../../domain/board/board_language.dart';
import '../care_bridge_theme.dart';
import '../widgets/communication_choice_card.dart';
import '../widgets/fitted_text.dart';
import '../widgets/touch_gate.dart';
import 'board_grid_layout.dart';

/// The choices on the open page, all of them in sight.
class ChoiceGrid extends StatefulWidget {
  const ChoiceGrid({
    required this.page,
    required this.slots,
    required this.languages,
    required this.selectedId,
    required this.spacing,
    required this.isSettling,
    required this.onActivate,
    required this.whenEmpty,
    required this.layout,
    super.key,
  });

  /// Tells one page, or one part of it, from another.
  final Object page;

  /// Null is an empty place.
  final List<BoardChoice?> slots;
  final List<BoardLanguage> languages;
  final String? selectedId;
  final double spacing;

  /// Whether the page only just opened. A touch that begins meanwhile does
  /// not choose.
  final ValueGetter<bool> isSettling;
  final void Function(BoardChoice choice) onActivate;

  /// Shown when the page has nothing to choose.
  final (BoardLanguage, String) whenEmpty;

  /// Has a place for each of [slots].
  final BoardGridLayout layout;

  @override
  State<ChoiceGrid> createState() => _ChoiceGridState();
}

class _ChoiceGridState extends State<ChoiceGrid> {
  final _focus = FocusNode(
    debugLabel: 'choices',
    canRequestFocus: false,
    skipTraversal: true,
  );

  /// The cards as they were made last. Flutter skips a card that is the very
  /// same one, so choosing one does not lay out the words of all the others.
  final _cards = <String, CommunicationChoiceCard>{};

  CommunicationChoiceCard _card(BoardChoice choice) {
    final isSelected = choice.id == widget.selectedId;
    final last = _cards[choice.id];
    if (last != null &&
        last.choice == choice &&
        last.isSelected == isSelected &&
        listEquals(last.languages, widget.languages)) {
      return last;
    }
    return _cards[choice.id] = CommunicationChoiceCard(
      choice: choice,
      languages: widget.languages,
      isSelected: isSelected,
      onActivate: () => widget.onActivate(choice),
    );
  }

  /// A keyboard or switch that opened another page carries on there, at its
  /// first choice.
  @override
  void didUpdateWidget(ChoiceGrid oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.page == oldWidget.page || !_focus.hasFocus) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focus.traversalDescendants.firstOrNull?.requestFocus();
    });
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Focus(
    focusNode: _focus,
    includeSemantics: false,
    child: KeyedSubtree(
      key: ValueKey(widget.page),
      child: widget.slots.every((choice) => choice == null)
          ? _EmptyPage(widget.whenEmpty)
          : GridView.builder(
              key: const Key('communication-grid'),
              padding: EdgeInsets.zero,
              clipBehavior: Clip.none,
              // A drag never shifts what is under a finger.
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: widget.layout.columns,
                crossAxisSpacing: widget.spacing,
                mainAxisSpacing: widget.spacing,
                mainAxisExtent: widget.layout.cellSize.height,
              ),
              itemCount: widget.slots.length,
              itemBuilder: (context, index) {
                final choice = widget.slots[index];
                return choice == null
                    ? const SizedBox()
                    : TouchGate(
                        isClosed: widget.isSettling,
                        child: _card(choice),
                      );
              },
            ),
    ),
  );
}

class _EmptyPage extends StatelessWidget {
  const _EmptyPage(this.text);
  final (BoardLanguage, String) text;

  @override
  Widget build(BuildContext context) {
    final (language, words) = text;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: FittedText(
          words,
          key: const Key('empty-page'),
          maxLines: 4,
          style: TextStyle(
            locale: language.locale,
            color: CareBridgePalette.of(context).ink,
            fontSize: 22,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
