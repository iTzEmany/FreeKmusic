import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../providers/settings_providers.dart';
import '../../../providers/share_providers.dart';
import '../../shell/shell_nav.dart';
import '../../widgets/prompt_name.dart';
import '../devices/devices_sheet.dart';
import '../jam/jam_outputs_sheet.dart';
import '../share/share_screen.dart';
import 'jam_remote_settings.dart';
import 'settings_value_tile.dart';

class DevicesTile extends StatelessWidget {
  const DevicesTile({super.key});

  @override
  Widget build(BuildContext context) => ListTile(
    title: Text(context.l10n.devicesTitle),
    subtitle: Text(context.l10n.devicesSettingsHint),
    trailing: const Icon(Icons.chevron_right_rounded),
    onTap: () => DevicesSheet.show(context),
  );
}

class ManualConnectionTile extends ConsumerWidget {
  const ManualConnectionTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final on = ref.watch(settingsProvider.select((s) => s.receiveFromLan));
    return ListTile(
      title: Text(context.l10n.shareTitle),
      subtitle: Text(on ? context.l10n.manualConnectionOn : context.l10n.devicesMore),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ShareScreen(openDevices: () => DevicesSheet.show(context)),
        ),
      ),
    );
  }
}

class ContinueHereTile extends ConsumerWidget {
  const ContinueHereTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => SwitchListTile(
    title: Text(context.l10n.continueSuggestSetting),
    subtitle: Text(context.l10n.continueSuggestSettingHint),
    value: ref.watch(settingsProvider.select((s) => s.suggestContinueHere)),
    onChanged: ref.read(settingsProvider.notifier).setSuggestContinueHere,
  );
}

class JamRemoteTile extends StatelessWidget {
  const JamRemoteTile({super.key});

  @override
  Widget build(BuildContext context) => ListTile(
    title: Text(context.l10n.jamRemoteTitle),
    trailing: const Icon(Icons.chevron_right_rounded),
    onTap: () => ShellNav.open<void>(context, const JamRemoteSettings()),
  );
}

class DeviceNameTile extends ConsumerWidget {
  const DeviceNameTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => SettingsValueTile(
    title: context.l10n.shareDeviceName,
    value: ref.watch(deviceNameProvider),
    onTap: () => _editDeviceName(context, ref),
  );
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
  ref.read(settingsProvider.notifier).update((s) => s.copyWith(deviceName: name));
}

/// «Jam sulla cassa»: the Bluetooth outputs come from the native side.
class SpeakerJamTile extends StatelessWidget {
  const SpeakerJamTile({super.key});

  @override
  Widget build(BuildContext context) => ListTile(
    title: Text(context.l10n.speakerJamSection),
    subtitle: Text(context.l10n.speakerJamHint),
    trailing: const Icon(Icons.chevron_right_rounded),
    onTap: () => JamOutputsSheet.show(context),
  );
}
