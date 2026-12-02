
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/platform.dart';
import '../services/audio/bluetooth_outputs.dart';
import '../services/audio/resume_on_connect.dart';
import 'jam_providers.dart';
import 'player_providers.dart' show audioHandlerProvider;
import 'settings_providers.dart';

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
