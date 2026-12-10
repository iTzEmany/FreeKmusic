import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../l10n/l10n_ext.dart';
import '../settings_group.dart';
import '../../../../core/platform.dart';
import '../../../../providers/jam_gate_providers.dart';
import '../../../../providers/settings_providers.dart';
import '../../../../providers/share_providers.dart';
import '../../../shell/shell_nav.dart';
import '../../../widgets/prompt_name.dart';
import '../../devices/devices_sheet.dart';
import '../../jam/jam_outputs_sheet.dart';
import '../../share/share_screen.dart';
import '../jam_gate_tiles.dart';
import '../jam_remote_settings.dart';
import '../mobile_data_tiles.dart';
import '../trusted_devices_tiles.dart';

List<SettingsGroup> networkGroups(BuildContext context, WidgetRef ref) {
  final l = context.l10n;
  final s = ref.watch(
    settingsProvider.select((c) => (receiveFromLan: c.receiveFromLan, suggestContinueHere: c.suggestContinueHere)),
  );
  final notifier = ref.read(settingsProvider.notifier);
  return [
    if (!isDesktop) ...mobileDataGroups(context, ref), // the desktop probe is never metered
    SettingsGroup(
      title: l.settingsLocalNetwork,
      children: [
        ListTile(
          leading: const Icon(Icons.devices_rounded),
          title: Text(l.devicesTitle),
          subtitle: Text(l.devicesSettingsHint),
          onTap: () => DevicesSheet.show(context),
        ),
        ListTile(
          leading: const Icon(Icons.wifi_tethering),
          title: Text(l.shareTitle),
          subtitle: Text(
            s.receiveFromLan ? l.manualConnectionOn : l.devicesMore,
          ),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) =>
                  ShareScreen(openDevices: () => DevicesSheet.show(context)),
            ),
          ),
        ),
        SwitchListTile(
          title: Text(l.continueSuggestSetting),
          subtitle: Text(l.continueSuggestSettingHint),
          value: s.suggestContinueHere,
          onChanged: notifier.setSuggestContinueHere,
        ),
        ListTile(
          leading: const Icon(Icons.public),
          title: Text(l.jamRemoteTitle),
          onTap: () => ShellNav.open<void>(context, const JamRemoteSettings()),
        ),
        ownFingerprintTile(context, ref),
        ListTile(
          leading: const Icon(Icons.badge_outlined),
          title: Text(l.shareDeviceName),
          subtitle: Text(ref.watch(deviceNameProvider)),
          onTap: () => _editDeviceName(context, ref),
        ),
      ],
    ),
    ..._trustedGroup(context, ref),
    ...jamGateGroups(context, ref.read(jamGateProvider)),
    ..._speakerGroup(context),
  ];
}

Future<void> _editDeviceName(BuildContext context, WidgetRef ref) async {
  final l = context.l10n;
  final name = await promptName(
    context,
    initial: ref.read(deviceNameProvider),
    confirmLabel: l.save,
    title: l.shareDeviceName,
    hint: l.shareDeviceName,
  );
  if (name == null) return;
  ref
      .read(settingsProvider.notifier)
      .update((s) => s.copyWith(deviceName: name));
}

/// «Dispositivi fidati»: only once something is paired.
List<SettingsGroup> _trustedGroup(BuildContext context, WidgetRef ref) {
  final tiles = trustedDevicesTiles(context, ref);
  if (tiles.isEmpty) return const [];
  return [SettingsGroup(title: context.l10n.trustedSection, children: tiles)];
}

/// «Jam sulla cassa»: Android only (the Bluetooth outputs come from the native side).
List<SettingsGroup> _speakerGroup(BuildContext context) {
  if (!isAndroid) return const [];
  return [
    SettingsGroup(
      title: context.l10n.speakerJamSection,
      children: [
        ListTile(
          leading: const Icon(Icons.speaker_rounded),
          title: Text(context.l10n.speakerJamSection),
          subtitle: Text(context.l10n.speakerJamHint),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => JamOutputsSheet.show(context),
        ),
      ],
    ),
  ];
}
