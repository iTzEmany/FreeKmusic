import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/platform.dart';
import '../../../../l10n/l10n_ext.dart';
import '../../../../providers/jam_gate_providers.dart';
import '../mobile_data_tiles.dart';
import '../registry/setting_key.dart';
import '../settings_group.dart';
import '../../../../providers/share_providers.dart';
import '../network_tiles.dart';
import '../jam_gate_tiles.dart';
import '../trusted_devices_tiles.dart';

List<Widget> networkGroups(BuildContext context, WidgetRef ref) {
  final l = context.l10n;
  final gate = ref.read(jamGateProvider);
  return [
    if (!isDesktop) ...mobileDataGroups(context, ref), // the desktop probe is never metered
    SettingsGroup(
      title: l.settingsLocalNetwork,
      children: [
        setting('N6', const DevicesTile()),
        setting('N7', const ManualConnectionTile()),
        setting('N8', const ContinueHereTile()),
        setting('N9', const JamRemoteTile()),
        setting('N12', const OwnFingerprintTile()),
        setting('N13', const DeviceNameTile()),
      ],
    ),
    // «Dispositivi fidati»: only once something is paired.
    if (ref.watch(trustedDevicesProvider).all.isNotEmpty)
      SettingsGroup(title: l.trustedSection, children: [setting('N14', const TrustedDevicesTiles())]),
    // Its own groups; nothing while nobody is blocked or suspended.
    if (gate.blocked.isNotEmpty || gate.suspended.isNotEmpty) setting('N15', const JamGateTiles()),
    if (isAndroid) SettingsGroup(title: l.speakerJamSection, children: [setting('N16', const SpeakerJamTile())]),
  ];
}
