import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../l10n/l10n_ext.dart';
import '../settings_group.dart';
import '../../../../core/app_info.dart';
import '../../../../core/platform.dart';
import '../../../../providers/settings_providers.dart';
import '../../../../providers/tray_providers.dart';
import '../advanced_section.dart';
import '../log_export_tile.dart';
import '../report_issue_tile.dart';
import '../update_tiles.dart';

Widget _closeToTrayTile(BuildContext context, WidgetRef ref) {
  final l = context.l10n;
  final available = ref.watch(trayAvailableProvider);
  return SwitchListTile(
    key: const ValueKey('close-to-tray'),
    title: Text(l.closeToTray),
    subtitle: Text(available ? l.closeToTrayHint : l.closeToTrayUnavailable),
    value:
        available && ref.watch(settingsProvider.select((s) => s.closeToTray)),
    onChanged: available
        ? (v) => ref
              .read(settingsProvider.notifier)
              .update((c) => c.copyWith(closeToTray: v))
        : null,
  );
}

List<SettingsGroup> advancedGroups(BuildContext context, WidgetRef ref) {
  final l = context.l10n;
  return [
    if (isDesktop) SettingsGroup(children: [_closeToTrayTile(context, ref)]),
    SettingsGroup(
      title: l.settingsAdvanced,
      children: const [AdvancedSettingsTiles(), RememberedValuesTile()],
    ),
    SettingsGroup(
      title: l.settingsAbout,
      children: [
        ListTile(
          leading: const Icon(Icons.info_outline),
          title: Text(l.appVersion(kAppVersion)),
        ),
        ListTile(
          leading: const Icon(Icons.description_outlined),
          title: Text(l.licenses),
          subtitle: Text(l.aboutLicenseGpl),
          onTap: () => showLicensePage(context: context),
        ),
        ListTile(
          key: const ValueKey('about-cedict'),
          leading: const Icon(Icons.translate_rounded),
          title: const Text('CC-CEDICT'),
          subtitle: SelectableText(l.aboutCedictBody),
        ),
        ...updateTiles(context, ref),
        const LogExportTile(),
        const ReportIssueTile(),
      ],
    ),
  ];
}

