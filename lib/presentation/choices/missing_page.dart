import 'package:material_ui/material_ui.dart';

import '../../application/board_library_controller.dart';
import '../messages.dart';
import '../widgets/board_edit_status.dart';
import '../widgets/caregiver_widgets.dart';

/// Shown by a page when what it is about has gone, for example after undoing
/// the change that added it. Its status bar can bring it back.
class MissingPage extends StatelessWidget {
  const MissingPage({
    required this.library,
    required this.name,
    required this.title,
    required this.message,
    super.key,
  });
  final BoardLibraryController library;

  /// Begins the keys, as on the page this is shown instead of.
  final String name;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) => CaregiverScaffold(
    title: title,
    status: boardEditStatus(context, library, key: Key('$name-status')),
    children: [
      Text(
        message,
        key: Key('$name-missing'),
        style: caregiverBodyStyle(context),
      ),
      const SizedBox(height: 16),
      CaregiverButton(
        key: Key('$name-back-to-board'),
        icon: Icons.arrow_back_rounded,
        label: context.messages.backToBoard,
        filled: true,
        onPressed: () => goBackToBoard(context),
      ),
    ],
  );
}
