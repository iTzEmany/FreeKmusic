import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/platform.dart';
import '../services/audio/bluetooth_outputs.dart';
import '../services/audio/resume_on_connect.dart';
import 'jam_providers.dart';
import 'releases_providers.dart' show launchTargetProvider;
import 'player_providers.dart' show audioHandlerProvider;
import 'settings_providers.dart';

/// The extra of the «Riprendi» notification, read as a launch target (R94).
const kResumeLaunchTarget = 'resume';

/// Started from the app root; inert off Android.
final resumeOnConnectProvider = Provider<void>((ref) {
  if (!isAndroid) return;
  final handler = ref.watch(audioHandlerProvider);
  final r = ResumeOnConnect(
    connected: bluetoothConnected,
    chosen: () => ref.read(settingsProvider).resumeDevices.toSet(),
    bluetoothActive: bluetoothOutputActive,
    busy: () {
      final jam = ref.read(jamProvider).phase;
      return handler.isPlaying ||
          handler.wantsPlay ||
          handler.hasRemote ||
          jam == JamPhase.requesting ||
          jam == JamPhase.active;
    },
    queueReady: () => handler.queueIds.isNotEmpty,
    play: () async {
      try {
        await handler.play();
      } catch (_) {
        // play() already asked for playback: undo it, or wantsPlay blocks every later resume.
        await handler.pause();
        rethrow;
      }
    },
  );
  // The «Riprendi» notification opens the app with this target (R-341).
  ref.listen(launchTargetProvider, (_, t) {
    if (t.value?.name == kResumeLaunchTarget) {
      unawaited(cancelResumeNotification());
      unawaited(r.resumeNow());
    }
  });
  // Playing by any route (the app opened by hand) makes the notification stale.
  final playing = handler.playbackState
      .map((s) => s.playing)
      .distinct()
      .where((p) => p)
      .listen((_) => unawaited(cancelResumeNotification()));
  ref.onDispose(playing.cancel);
  // The closed-app paths must not start or notify during a Jam (they cannot ask the player).
  ref.listen(
    jamProvider.select(
      (j) => j.phase == JamPhase.requesting || j.phase == JamPhase.active,
    ),
    (_, blocked) => unawaited(setResumeBlocked(blocked)),
    fireImmediately: true,
  );
  // The closed-app receiver needs the addresses and is on only when there are some (R121).
  ref.listen(
    settingsProvider.select((s) => s.resumeDevices),
    (_, a) => unawaited(setResumeDevices(a)),
    fireImmediately: true,
  );
  ref.onDispose(r.dispose);
});

/// Paired Bluetooth audio devices (connected or not), read again on every change.
final resumeDevicesSeenProvider = FutureProvider.autoDispose<BluetoothSnapshot>(
  (ref) {
    final sub = bluetoothChanged.listen((_) => ref.invalidateSelf());
    ref.onDispose(sub.cancel);
    return fetchBondedBluetooth();
  },
);

/// Addresses with a system association, or null where Android has none (before 12).
final companionAssociationsProvider = FutureProvider.autoDispose<Set<String>?>(
  (ref) async =>
      await companionSupported() ? await companionAssociations() : null,
);
