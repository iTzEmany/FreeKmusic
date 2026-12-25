import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants.dart';
import '../../../../l10n/l10n_ext.dart';
import '../cleanup_tiles.dart';
import '../offline_tiles.dart';
import '../registry/setting_key.dart';
import '../settings_group.dart';
import '../library_tiles.dart';
import '../quality_tiles.dart';
import '../stream_cache_tile.dart';

List<SettingsGroup> libraryGroups(BuildContext context, WidgetRef ref) {
  final l = context.l10n;
  return [
    SettingsGroup(
      title: l.settingsLibrary,
      children: [setting('L1', const AudioPermissionTile()), setting('L2', const ScannedFoldersTile()), setting('L3', const AddFolderTile()), setting('L4', const RescanTile())],
    ),
    SettingsGroup(
      title: l.storageGroupTitle,
      children: [
        if (kEnableYoutube) setting('L5', const StorageModeTile()),
        setting('L6', const StreamCacheTile()),
        const OfflineTiles(),
        setting('L12', const QualityTile(stream: true)),
        setting('L13', const FreeSpaceTile()),
      ],
    ),
    SettingsGroup(
      title: l.cleanupSection,
      children: cleanupTiles(context, ref),
    ),
  ];
}
