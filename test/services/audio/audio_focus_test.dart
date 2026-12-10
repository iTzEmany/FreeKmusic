import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// F-1329: the app takes audio focus, ducking and «becoming noisy» from just_audio's defaults
/// (`handleInterruptions: true`: pause on focus loss or unplugged headphones, resume after a
/// transient loss; AudioAttributes applied from the audio_session config). This pins that no
/// player in `lib/` turns them off.
void main() {
  final sources = Directory('lib')
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('.dart'))
      .map((f) => MapEntry(f.path, f.readAsStringSync()))
      .toList();

  test('no player opts out of interruption handling or audio attributes', () {
    final offenders = [
      for (final s in sources)
        if (RegExp(r'handleInterruptions\s*:\s*false|androidApplyAudioAttributes\s*:\s*false').hasMatch(s.value)) s.key,
    ];
    expect(offenders, isEmpty);
  });

  test('every AudioPlayer is built without arguments that disable focus handling', () {
    final built = [
      for (final s in sources) ...RegExp(r'\bAudioPlayer\(([^)]*)\)').allMatches(s.value).map((m) => m.group(1)!),
    ];
    expect(built, isNotEmpty);
    for (final args in built) {
      expect(args, isNot(contains('handleInterruptions')));
      expect(args, isNot(contains('androidApplyAudioAttributes')));
    }
  });
}
