import 'package:material_ui/material_ui.dart';

import '../../domain/board/board.dart';
import '../../domain/board/board_choice.dart';
import '../messages.dart';
import '../widgets/caregiver_widgets.dart';
import '../widgets/choice_picture.dart';
import 'choice_text.dart';
import 'picture_row.dart';

/// One choice of a board as a large button: its picture, words, and whether
/// it is a folder or hidden, read by screen readers as one sentence.
class ChoiceRow extends StatelessWidget {
  const ChoiceRow({
    required this.board,
    required this.choice,
    required this.position,
    required this.count,
    required this.onOpen,
    this.showsPlace = false,
    super.key,
  });
  final Board board;
  final BoardChoice choice;

  /// Where it is among the [count] choices listed.
  final int position;
  final int count;
  final VoidCallback? onOpen;

  /// Whether to say where on the board it is, in a list of choices from
  /// different places.
  final bool showsPlace;

  @override
  Widget build(BuildContext context) {
    final messages = context.messages;
    final text = ChoiceText(messages, board);
    final body = caregiverBodyStyle(context);
    final label = text.labels(choice);
    final phrase = text.phrases(choice);
    final place = board.placeOf(choice.id)!;
    final where = showsPlace ? text.where(place) : null;
    final inside = switch (choice.folder) {
      null => null,
      final folder => messages.folderCount(folder.choices.length),
    };
    final hidden = !choice.isVisible
        ? messages.choiceHiddenBadge
        : showsPlace
        ? text.hiddenAround(place)
        : null;
    final state = [?where, ?inside, text.visibility(choice)].join('. ');
    return PictureRow(
      picture: ChoiceSwatch(choice: choice, size: PictureRow.pictureSize),
      title: label,
      trailing: Icons.chevron_right_rounded,
      semanticLabel: choice.isSpoken
          ? messages.choiceRow(
              label,
              asSentence(phrase),
              state,
              position,
              count,
            )
          : messages.choiceRowSilent(label, state, position, count),
      semanticHint: messages.choiceRowHint,
      onPressed: onOpen,
      details: [
        if (choice.isSpoken) Text(phrase, style: body),
        if (where != null) Text(where, style: body),
        if (inside != null)
          PictureRowNote(icon: Icons.folder_rounded, text: inside),
        if (hidden != null)
          PictureRowNote(
            key: Key('choices-hidden-${choice.id}'),
            icon: Icons.visibility_off_rounded,
            text: hidden,
          ),
      ],
    );
  }
}
