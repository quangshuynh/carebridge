import 'package:flutter/foundation.dart';

import 'board.dart';
import 'board_choice.dart';

enum BoardPageKind { home, folder, favorites, recent }

/// A page the communicator can open.
@immutable
class BoardPage {
  const BoardPage._(this.kind, [this.folderId]);
  const BoardPage.folder(String id) : this._(BoardPageKind.folder, id);

  static const home = BoardPage._(BoardPageKind.home);
  static const favorites = BoardPage._(BoardPageKind.favorites);
  static const recent = BoardPage._(BoardPageKind.recent);

  final BoardPageKind kind;

  /// The choice whose folder this is; null for every other page.
  final String? folderId;

  /// Every page the communicator can open on [board], the home page first.
  static List<BoardPage> openOn(Board board) => [
    home,
    for (final choice in board.everyChoice)
      if (choice.opensFolder && board.isShown(choice.id))
        BoardPage.folder(choice.id),
    for (final page in [favorites, recent])
      if (page.isOpenOn(board)) page,
  ];

  /// Whether the communicator can be on this page of [board] now.
  bool isOpenOn(Board board) => switch (kind) {
    BoardPageKind.home => true,
    BoardPageKind.folder =>
      board.isShown(folderId!) && board.byId(folderId!)!.opensFolder,
    BoardPageKind.favorites => board.options.showsFavorites,
    BoardPageKind.recent => board.options.showsRecent,
  };

  /// The places on this page of [board], in order. Null is an empty place.
  List<BoardChoice?> slotsOn(
    Board board, {
    List<String> recentIds = const [],
  }) => switch (kind) {
    BoardPageKind.home => board.slotsIn(BoardPlace.home),
    BoardPageKind.folder => board.slotsIn(BoardPlace.folder(folderId!)),
    BoardPageKind.favorites => board.shownFavorites,
    BoardPageKind.recent => [
      for (final id in recentIds)
        if (board.isShown(id)) board.byId(id)!,
    ],
  };

  @override
  bool operator ==(Object other) =>
      other is BoardPage && other.kind == kind && other.folderId == folderId;

  @override
  int get hashCode => Object.hash(kind, folderId);

  @override
  String toString() => 'BoardPage(${kind.name}${folderId ?? ''})';
}
