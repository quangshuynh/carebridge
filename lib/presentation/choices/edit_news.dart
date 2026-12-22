import 'package:flutter/widgets.dart';

import '../../application/board_library_controller.dart';
import '../../domain/board/board.dart';
import '../../domain/board/board_library.dart';
import '../caregiver_route.dart';

/// For a page that opens others and then says, in their words, what was
/// changed there: how many choices were added, or which one was deleted.
mixin EditNews<T extends StatefulWidget> on State<T> {
  BoardLibraryController get library;

  BoardEditResult? _change;
  String? _words;

  /// Words about the latest change. Null when nobody has any, and as soon as
  /// anything else is changed or undone.
  String? get news => identical(library.lastResult, _change) ? _words : null;

  /// Opens [page], and tells the words it is closed with.
  Future<void> open(WidgetBuilder page) async {
    library.clearResult();
    final words = await Navigator.of(context)
        .push(caregiverRoute<String>(context, page));
    if (mounted && words != null) tell(words);
  }

  void tell(String words) => setState(() {
    _change = library.lastResult;
    _words = words;
  });
}

/// For a page that closes once its change is saved, and then has the page
/// before it say what changed. Until it has closed it goes on showing the
/// boards as they were, so nothing on it changes on the way out.
mixin ClosingEdit<T extends StatefulWidget> on State<T> {
  BoardLibraryController get library;

  BoardLibrary? _before;

  /// The boards to show.
  BoardLibrary get shown => _before ?? library.library;

  /// Whether the change is being saved, or the page closes after it.
  bool get isClosing => _before != null;

  /// Changes a board, then closes the page with [words] about it. The page
  /// stays when nothing was saved, or when the caregiver has already left it.
  Future<void> editAndClose(
    String boardId,
    Board Function(Board board) change,
    String words,
  ) async {
    if (isClosing) return;
    setState(() => _before = library.library);
    final result = await library.edit(boardId, change);
    if (!mounted) return;
    if (result.isSaved && (ModalRoute.isCurrentOf(context) ?? false)) {
      Navigator.of(context).pop(words);
    } else {
      setState(() => _before = null);
    }
  }
}
