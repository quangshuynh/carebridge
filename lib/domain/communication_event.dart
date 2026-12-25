import 'package:flutter/foundation.dart';

/// One accepted choice. Kept in memory for this session only.
@immutable
class CommunicationEvent {
  const CommunicationEvent({
    required this.choiceId,
    required this.phrase,
    required this.occurredAt,
  });
  final String choiceId;
  final String phrase;
  final DateTime occurredAt;
}
