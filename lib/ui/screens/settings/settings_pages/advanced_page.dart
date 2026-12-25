import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/platform.dart';
import '../../../../l10n/l10n_ext.dart';
import '../advanced_section.dart';
import '../registry/setting_key.dart';
import '../settings_group.dart';
import '../about_tiles.dart';
import '../log_export_tile.dart';
import '../report_issue_tile.dart';
import '../update_tiles.dart';

List<SettingsGroup> advancedGroups(BuildContext context, WidgetRef ref) {
  final l = context.l10n;
  return [
    if (isDesktop) SettingsGroup(children: [setting('I1', const CloseToTrayTile())]),
    SettingsGroup(
      title: l.settingsAdvanced,
      children: [const AdvancedSettingsTiles(), setting('I5', const RememberedValuesTile())],
    ),
    SettingsGroup(
      title: l.settingsAbout,
      children: [
        setting('I6', const VersionTile()),
        setting('I7', const LicensesTile()),
        setting('I8', const CedictTile()),
        setting('I9', const UpdateCheckTile()),
        setting('I10', const WhatsNewTile()),
        setting('I11', const UpdateOnStartTile()),
        setting('I12', const LogExportTile()),
        setting('I13', const ReportIssueTile()),
      ],
    ),
  ];
}
