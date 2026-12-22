import 'package:flutter/foundation.dart';

import '../board/board_library.dart';
import '../board/media_ref.dart';
import '../preferences/preferences.dart';

/// Everything a CareBridge backup carries: the caregiver's settings, every
/// board, and the photographs and recordings the boards use. Never anything
/// about who uses the app or what they communicated.
@immutable
class Backup {
  const Backup({
    required this.preferences,
    required this.library,
    this.media = const {},
    this.hasAllPreferences = true,
  });

  /// The settings in the file. An import uses [preferencesOver] instead.
  final Preferences preferences;

  /// Every board. Null only for a version 1 file, made before choices could
  /// be changed; importing one leaves the boards as they are.
  final BoardLibrary? library;

  /// The content of every photograph and recording [library] uses.
  final Map<MediaRef, Uint8List> media;

  /// False for version 1 and 2 files, which knew no setting but high contrast.
  final bool hasAllPreferences;

  /// The settings after importing this where [current] is in use. Settings
  /// the file's version did not know yet stay as they are.
  Preferences preferencesOver(Preferences current) => hasAllPreferences
      ? preferences
      : current.copyWith(
          display: current.display.copyWith(
            highContrast: preferences.display.highContrast,
          ),
        );
}

/// Why a file was not accepted as a backup, or could not be made.
enum BackupProblem {
  /// Larger than any backup may be.
  tooLarge,

  /// Empty, or some other kind of file: not a CareBridge backup at all.
  notBackup,

  /// A CareBridge backup from a newer, unsupported version.
  newerVersion,

  /// A CareBridge backup that is cut off or damaged, or that has something
  /// missing, unknown, repeated, or invalid in it.
  invalidContent,
}

class BackupException implements Exception {
  const BackupException(this.problem, this.detail);
  final BackupProblem problem;

  /// For developers and tests; never shown to the caregiver.
  final String detail;

  @override
  String toString() => 'BackupException(${problem.name}): $detail';
}
