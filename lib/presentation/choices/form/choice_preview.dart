import 'package:material_ui/material_ui.dart';

import '../../../domain/board/board_choice.dart';
import '../../../domain/board/board_language.dart';
import '../../../domain/choice_visual_catalog.dart';
import '../../care_bridge_theme.dart';
import '../../messages.dart';
import '../../widgets/caregiver_widgets.dart';
import '../../widgets/communication_choice_card.dart';
import '../../widgets/fitted_text.dart';

/// A choice as it will look on the board, only to look at.
class ChoicePreview extends StatelessWidget {
  const ChoicePreview({
    required this.words,
    required this.languages,
    required this.picture,
    required this.colorId,
    super.key,
  });
  final Map<BoardLanguage, ChoiceWords> words;

  /// The languages the board shows.
  final List<BoardLanguage> languages;

  /// Null while nothing is picked.
  final ChoicePicture? picture;
  final String colorId;

  static const _noWords = ChoiceWords(label: '', phrase: '');

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: IgnorePointer(
      child: switch (picture) {
        null => _withoutPicture(context),
        final picture => CommunicationChoiceCard(
          choice: BoardChoice(
            id: 'preview',
            words: words.isEmpty ? {languages.first: _noWords} : words,
            picture: picture,
            colorId: colorId,
          ),
          languages: languages,
          isSelected: false,
          onActivate: () {},
        ),
      },
    ),
  );

  Widget _withoutPicture(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: ChoiceVisualCatalog.colorById(colorId)!.color,
      borderRadius: BorderRadius.circular(24),
      border: Border.all(
        color: CareBridgePalette.of(context).idleBorder,
        width: 2,
      ),
    ),
    child: FittedText(
      context.messages.formPreviewEmpty,
      maxLines: 4,
      style: caregiverBodyStyle(context),
    ),
  );
}
