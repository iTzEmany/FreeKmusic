import 'package:flutter/widgets.dart' show AppLifecycleListener;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/audio/codecore_audio_handler.dart';
import 'jam_providers.dart';

/// Gives the handler's «removed from the recents» (Android, D-1150) what it needs from the app.
/// The returned listener cancels a stop still waiting once the app is opened again.
AppLifecycleListener wireTaskRemoval(ProviderContainer c, CodecoreAudioHandler handler,
    {required Future<void> Function() save}) {
  final removal = handler.taskRemoval
    ..save = save
    ..jamOpen = () {
      if (!c.read(jamProvider.exists)) return false;
      final s = c.read(jamProvider);
      return s.active || s.phase == JamPhase.requesting || c.read(jamProvider.notifier).hostStarting;
    }
    ..closeWaiting = () async {
      if (c.read(jamProvider.exists) && c.read(jamProvider).phase == JamPhase.idle) await c.read(jamProvider.notifier).end();
    };
  return AppLifecycleListener(onResume: removal.reopened);
}
