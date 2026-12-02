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
    mayPlay: () {
      final jam = ref.read(jamProvider).phase;
      return !handler.isPlaying &&
          !handler.wantsPlay &&
          !handler.hasRemote &&
          jam != JamPhase.requesting &&
          jam != JamPhase.active &&
          handler.queueIds.isNotEmpty;
    },
    play: handler.play,
  );
  // The «Riprendi» notification opens the app with this target (R-341).
  ref.listen(launchTargetProvider, (_, t) {
    if (t.value == kResumeLaunchTarget) unawaited(r.resumeNow());
  });
  // The closed-app receiver needs the addresses and is on only when there are some (R121).
  ref.listen(
    settingsProvider.select((s) => s.resumeDevices),
    (_, a) => unawaited(setResumeDevices(a)),
    fireImmediately: true,
  );
  ref.onDispose(r.dispose);
});

/// Bluetooth devices connected now, read again on every change.
final resumeDevicesSeenProvider = FutureProvider.autoDispose<BluetoothSnapshot>(
  (ref) {
    final sub = bluetoothChanged.listen((_) => ref.invalidateSelf());
    ref.onDispose(sub.cancel);
    return fetchBluetoothOutputs();
  },
);

/// Addresses with a system association, or null where Android has none (before 12).
final companionAssociationsProvider = FutureProvider.autoDispose<Set<String>?>(
  (ref) async =>
      await companionSupported() ? await companionAssociations() : null,
);
