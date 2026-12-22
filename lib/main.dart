import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'infrastructure/device_speech_service.dart';
import 'infrastructure/file_board_library_store.dart';
import 'infrastructure/file_media_store.dart';
import 'infrastructure/file_picker_backup_files.dart';
import 'infrastructure/file_recent_choices_store.dart';
import 'infrastructure/flutter_tts_voice.dart';
import 'infrastructure/image_picker_photo_source.dart';
import 'infrastructure/microphone_voice_recorder.dart';
import 'infrastructure/platform_tactile_feedback.dart';
import 'infrastructure/recording_player.dart';
import 'infrastructure/shared_preferences_earlier_board.dart';
import 'infrastructure/shared_preferences_preferences_store.dart';
import 'infrastructure/shared_preferences_settings_code_store.dart';
import 'services/care_bridge_services.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final media = FileMediaStore();
  final earlierBoard = SharedPreferencesEarlierBoard();
  runApp(
    CareBridgeApp(
      services: CareBridgeServices(
        speech: DeviceSpeechService(
          voice: FlutterTtsVoice(),
          recordings: AudioplayersRecordingPlayer(media),
        ),
        tactileFeedback: const PlatformTactileFeedback(),
        boards: FileBoardLibraryStore(
          earlierBoard: earlierBoard.read,
          eraseEarlierBoard: earlierBoard.erase,
        ),
        preferences: SharedPreferencesPreferencesStore(),
        settingsCode: SharedPreferencesSettingsCodeStore(),
        recentChoices: FileRecentChoicesStore(),
        media: media,
        photos: ImagePickerPhotoSource(),
        recorder: MicrophoneVoiceRecorder(),
        backupFiles: const FilePickerBackupFiles(),
      ),
    ),
  );
}
