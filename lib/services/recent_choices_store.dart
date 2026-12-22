/// Which choices were made last on each board. Only their ids are kept, only
/// on this device, and only while a board shows its recent choices.
abstract interface class RecentChoicesStore {
  /// The ids for [boardId], latest first.
  Future<List<String>> load(String boardId);

  /// Replaces them; an empty list forgets the board.
  Future<void> save(String boardId, List<String> choiceIds);

  Future<void> erase();
}
