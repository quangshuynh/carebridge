import 'package:flutter/foundation.dart';

import 'backup_files.dart';
import 'board_library_store.dart';
import 'media_store.dart';
import 'photo_source.dart';
import 'preferences_store.dart';
import 'recent_choices_store.dart';
import 'settings_code_store.dart';
import 'speech_service.dart';
import 'tactile_feedback.dart';
import 'voice_recorder.dart';

/// Everything CareBridge needs from the device it runs on. Whatever is left
/// out is not offered, and without a store things are kept in memory only.
@immutable
class CareBridgeServices {
  const CareBridgeServices({
    required this.speech,
    this.tactileFeedback,
    this.boards,
    this.preferences,
    this.settingsCode,
    this.recentChoices,
    this.media,
    this.photos,
    this.recorder,
    this.backupFiles,
  });
  final SpeechService speech;
  final TactileFeedback? tactileFeedback;
  final BoardLibraryStore? boards;
  final PreferencesStore? preferences;
  final SettingsCodeStore? settingsCode;
  final RecentChoicesStore? recentChoices;
  final MediaStore? media;
  final PhotoSource? photos;
  final VoiceRecorder? recorder;
  final BackupFiles? backupFiles;
}
