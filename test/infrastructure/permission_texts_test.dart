// What iOS shows when it asks whether CareBridge may use the camera, the
// microphone, or photographs. The words are in three files, where a missing
// or outdated one would only be noticed on a device.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The texts of a strings file by their keys.
Map<String, String> _textsIn(String language) => {
  for (final line in RegExp(r'^"(\w+)" = "(.+)";$', multiLine: true).allMatches(
    File('ios/Runner/$language.lproj/InfoPlist.strings')
        .readAsStringSync()
        .replaceAll('\r\n', '\n'),
  ))
    line[1]!: line[2]!,
};

void main() {
  final asked = {
    for (final entry in RegExp(
      r'<key>(NS\w+UsageDescription)</key>\s*<string>(.+)</string>',
    ).allMatches(File('ios/Runner/Info.plist').readAsStringSync()))
      entry[1]!: entry[2]!,
  };

  test('iOS asks only for what CareBridge has a use for', () {
    expect(asked.keys, {
      'NSCameraUsageDescription',
      'NSMicrophoneUsageDescription',
      'NSPhotoLibraryUsageDescription',
    });
  });

  test('it asks with the same English words wherever it looks for them', () {
    expect(_textsIn('en'), asked);
  });

  test('it asks for each of them in Vietnamese too', () {
    final vietnamese = _textsIn('vi');
    expect(vietnamese.keys, asked.keys);
    for (final MapEntry(:key, :value) in vietnamese.entries) {
      expect(value, isNot(asked[key]));
    }
  });
}
