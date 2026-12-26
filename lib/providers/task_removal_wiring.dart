import 'dart:async';

import 'package:flutter/widgets.dart' show AppLifecycleListener;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/fire_and_log.dart';
import '../services/audio/codecore_audio_handler.dart';
import 'jam_providers.dart';
import 'share_hub.dart';

/// Gives the handler's «removed from the recents» (Android, D-1150) what it needs from the app.
/// The returned listener cancels a stop still waiting once the app is opened again.
AppLifecycleListener wireTaskRemoval(ProviderContainer c, CodecoreAudioHandler handler,
    {required Future<void> Function() save}) {
  final removal = handler.taskRemoval;
  StreamSubscription<void>? answers;
  removal
    ..save = save
    ..jamOpen = () {
      if (!c.read(jamProvider.exists)) return false;
      final s = c.read(jamProvider);
      // A request still waiting for an answer survives the removal, as with the invite sheet closed.
      final host = c.read(shareHubProvider.notifier).jamHost;
      final waiting = host?.waiting ?? false;
      if (waiting) {
        void settled() {
          answers = null;
          fireAndLog(removal.recheck(), 'removed from recents: after the last request');
        }

        answers ??= host!.changes.listen((_) {
          if (host.waiting) return;
          fireAndLog(answers!.cancel(), 'removed from recents: request listener');
          settled();
        }, onDone: settled); // the hub stopped: nobody can answer any more
      }
      return waiting || s.active || s.phase == JamPhase.requesting || c.read(jamProvider.notifier).hostStarting ||
          (s.phase == JamPhase.ended && handler.hasRemote); // still tearing down
    }
    ..closeWaiting = () async {
      if (c.read(jamProvider.exists) && c.read(jamProvider).phase == JamPhase.idle) await c.read(jamProvider.notifier).end();
    };
  return AppLifecycleListener(onResume: removal.reopened);
}
