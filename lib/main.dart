import 'package:flutter/material.dart';

import 'app.dart';
import 'infrastructure/device_speech_service.dart';
import 'infrastructure/file_media_store.dart';
import 'infrastructure/file_picker_backup_files.dart';
import 'infrastructure/flutter_tts_voice.dart';
import 'infrastructure/platform_tactile_feedback.dart';
import 'infrastructure/recording_player.dart';
import 'infrastructure/shared_preferences_board_choices_store.dart';
import 'infrastructure/shared_preferences_display_preferences_store.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Nothing is awaited before the first frame: speech configures itself on
  // first use and display preferences and choices load in the background, so
  // the board never waits for, or depends on, a voice or storage.
  runApp(
    CareBridgeApp(
      speechService: DeviceSpeechService(
        voice: FlutterTtsVoice(),
        recordings: AudioplayersRecordingPlayer(FileMediaStore()),
      ),
      tactileFeedback: const PlatformTactileFeedback(),
      displayPreferencesStore: SharedPreferencesDisplayPreferencesStore(),
      backupFiles: const FilePickerBackupFiles(),
      boardChoicesStore: SharedPreferencesBoardChoicesStore(),
    ),
  );
}
