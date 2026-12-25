import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../l10n/l10n_ext.dart';
import '../backup_section.dart';
import '../registry/setting_key.dart';
import '../settings_group.dart';
import '../auto_backup_tile.dart';

List<SettingsGroup> backupGroups(BuildContext context, WidgetRef ref) {
  final l = context.l10n;
  return [
    SettingsGroup(
      title: l.backupGroupTitle,
      children: [setting('B1', const AutoBackupTile()), ...backupTiles(context, ref)],
    ),
    SettingsGroup(children: playlistFileTiles(context, ref)),
    // The row carries the name: no group title repeating it (F-1422).
    SettingsGroup(children: [setting('B6', const MoveTile())]),
  ];
}
