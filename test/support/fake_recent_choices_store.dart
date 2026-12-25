import 'dart:async';

import 'package:carebridge/services/recent_choices_store.dart';

class FakeRecentChoicesStore implements RecentChoicesStore {
  FakeRecentChoicesStore([Map<String, List<String>> saved = const {}])
    : saved = {...saved};
  final Map<String, List<String>> saved;
  Object? error;
  Completer<void>? pendingLoad;

  @override
  Future<List<String>> load(String boardId) async {
    await pendingLoad?.future;
    if (error != null) throw error!;
    return saved[boardId] ?? const [];
  }

  @override
  Future<void> save(String boardId, List<String> choiceIds) async {
    if (error != null) throw error!;
    choiceIds.isEmpty ? saved.remove(boardId) : saved[boardId] = choiceIds;
  }

  @override
  Future<void> erase() async => saved.clear();
}
