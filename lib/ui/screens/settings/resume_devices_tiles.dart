import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../providers/resume_on_connect_providers.dart';
import '../../../providers/settings_providers.dart';
import '../../../services/audio/bluetooth_outputs.dart';

/// «Riprendi quando si collega» (R-339): one switch per Bluetooth device, saved by address.
class ResumeDevicesTiles extends ConsumerWidget {
  const ResumeDevicesTiles({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final chosen = ref.watch(settingsProvider.select((s) => s.resumeDevices));
    final snap =
        ref.watch(resumeDevicesSeenProvider).value ?? BluetoothSnapshot.empty;
    // A chosen device that is not connected now stays listed, to be switched off.
    final devices = [
      ...snap.outputs,
      for (final a in chosen)
        if (!snap.outputs.any((o) => o.address == a))
          BluetoothOutput(name: a, address: a),
    ];
    void set(String address, bool on) => ref
        .read(settingsProvider.notifier)
        .update(
          (c) => c.copyWith(
            resumeDevices: [
              ...c.resumeDevices.where((e) => e != address),
              if (on) address,
            ],
          ),
        );
    return Column(
      children: [
        ListTile(dense: true, title: Text(l.resumeHint)),
        if (!snap.permission)
          ListTile(
            leading: const Icon(Icons.bluetooth_disabled_rounded),
            title: Text(l.resumePermission),
            onTap: () async {
              await requestBluetoothPermission();
              ref.invalidate(resumeDevicesSeenProvider);
            },
          ),
        if (devices.isEmpty && snap.permission)
          ListTile(dense: true, title: Text(l.resumeNoDevices)),
        for (final o in devices)
          Semantics(
            label: l.resumeDevice(o.name),
            container: true,
            child: SwitchListTile(
              secondary: const Icon(Icons.bluetooth_audio_rounded),
              title: Text(o.name, maxLines: 1, overflow: TextOverflow.ellipsis),
              value: chosen.contains(o.address),
              onChanged: (v) => set(o.address, v),
            ),
          ),
      ],
    );
  }
}
