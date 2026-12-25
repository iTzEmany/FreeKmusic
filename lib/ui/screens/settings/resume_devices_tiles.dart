import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/l10n_ext.dart';
import 'registry/setting_key.dart';
import '../../../providers/resume_on_connect_providers.dart';
import '../../../providers/settings_providers.dart';
import '../../../services/audio/bluetooth_outputs.dart';
import '../../widgets/show_msg.dart';

/// «Riprendi quando si collega» (R-339) and «Riprendi da solo» (R-341).
class ResumeDevicesTiles extends StatelessWidget {
  const ResumeDevicesTiles({super.key});

  @override
  Widget build(BuildContext context) => Column(
    children: [
      setting('R15', const ResumeDeviceListTile()),
      setting('R16', const ResumeAutoTile()),
    ],
  );
}

/// One switch per Bluetooth device, saved by address.
class ResumeDeviceListTile extends ConsumerWidget {
  const ResumeDeviceListTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final chosen = ref.watch(settingsProvider.select((s) => s.resumeDevices));
    final snap =
        ref.watch(resumeDevicesSeenProvider).value ?? BluetoothSnapshot.empty;
    // A chosen device that is no longer paired stays listed, to be switched off.
    final devices = [
      ...snap.outputs,
      for (final a in chosen)
        if (!snap.outputs.any((o) => o.address == a))
          BluetoothOutput(name: a, address: a),
    ];
    final assoc = ref.watch(companionAssociationsProvider).value;
    Future<void> set(String address, bool on) async {
      ref
          .read(settingsProvider.notifier)
          .update(
            (c) => c.copyWith(
              resumeDevices: [
                ...c.resumeDevices.where((e) => e != address),
                if (on) address,
              ],
            ),
          );
      // Un-choosing drops the system association too.
      if (!on && (assoc?.contains(address) ?? false)) {
        await companionDisassociate(address);
        ref.invalidate(companionAssociationsProvider);
      }
    }

    return Column(
      children: [
        ListTile(dense: true, title: Text(l.resumeHint)),
        if (!snap.permission)
          ListTile(
            leading: const Icon(Icons.bluetooth_disabled_rounded),
            title: Text(l.resumePermission),
            onTap: () async {
              final granted = await requestBluetoothPermission();
              ref.invalidate(resumeDevicesSeenProvider);
              // Denied for good, Android shows no dialog any more: say where to go.
              if (!granted && context.mounted) {
                showMsg(context, l.resumePermissionDenied);
              }
            },
          ),
        if (!snap.ok)
          ListTile(dense: true, title: Text(l.resumeReadFailed))
        else if (devices.isEmpty && snap.permission)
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

/// The system association of every chosen device; nothing while none is chosen.
class ResumeAutoTile extends ConsumerWidget {
  const ResumeAutoTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final chosen = ref.watch(settingsProvider.select((s) => s.resumeDevices));
    final assoc = ref.watch(companionAssociationsProvider).value;
    if (assoc == null || chosen.isEmpty) return const SizedBox.shrink();
    Future<void> setAuto(bool on) async {
      for (final a in chosen) {
        if (on) {
          await companionAssociate(a);
        } else {
          await companionDisassociate(a);
        }
      }
      ref.invalidate(companionAssociationsProvider);
    }

    return SwitchListTile(
      secondary: const Icon(Icons.play_circle_outline_rounded),
      title: Text(l.resumeAuto),
      subtitle: Text(l.resumeAutoHint),
      value: chosen.every(assoc.contains),
      onChanged: setAuto,
    );
  }
}
