import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../l10n/l10n_ext.dart';
import '../settings_group.dart';
import '../../move/move_screens.dart';
import '../auto_backup_tile.dart';
import '../backup_section.dart';

List<SettingsGroup> backupGroups(BuildContext context, WidgetRef ref) {
  final l = context.l10n;
  return [
    SettingsGroup(
      title: l.backupGroupTitle,
      children: [const AutoBackupTile(), ...backupTiles(context, ref)],
    ),
    SettingsGroup(children: playlistFileTiles(context, ref)),
    // The row carries the name: no group title repeating it (F-1422).
    SettingsGroup(
      children: [
        ListTile(
          leading: const Icon(Icons.swap_horiz_rounded),
          title: Text(l.moveSection),
          subtitle: Text(l.moveSectionHint),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const MoveRolesScreen()),
          ),
        ),
      ],
    ),
  ];
}

