import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../l10n/l10n_ext.dart';
import '../settings_group.dart';
import '../../../../core/constants.dart';
import '../../../../data/settings/settings_store.dart' show StorageMode;
import '../../../../providers/folder_actions.dart';
import '../../../../providers/library_check_providers.dart'
    show LibraryCheckSection;
import '../../../../providers/library_providers.dart';
import '../../../../providers/permission_providers.dart';
import '../../../../providers/settings_providers.dart';
import '../../../widgets/choice_dialog.dart';
import '../../library/folders_sheet.dart';
import '../../library/library_check_screen.dart';
import '../cleanup_tiles.dart';
import '../offline_tiles.dart';
import '../quality_tiles.dart';
import '../stream_cache_tile.dart';

List<SettingsGroup> libraryGroups(BuildContext context, WidgetRef ref) {
  final l = context.l10n;
  final folders = ref.watch(foldersProvider).value ?? const [];
  final missing = ref.watch(missingTracksProvider).value ?? const [];
  final storageMode = ref.watch(settingsProvider.select((s) => s.storageMode));
  final hasPermission = ref.watch(audioPermissionProvider);
  return [
    SettingsGroup(
      title: l.settingsLibrary,
      children: [
        if (!hasPermission)
          ListTile(
            leading: const Icon(Icons.lock_outline),
            title: Text(l.audioPermissionBanner),
            trailing: TextButton(
              onPressed: ref.read(audioPermissionProvider.notifier).grant,
              child: Text(l.grantPermission),
            ),
          ),
        for (final f in folders)
          ListTile(
            leading: const Icon(Icons.folder),
            title: Text(f.path, maxLines: 1, overflow: TextOverflow.ellipsis),
            trailing: IconButton(
              tooltip: l.removeFolder,
              icon: const Icon(Icons.delete_outline),
              onPressed: () => confirmRemoveFolder(context, ref, f.id),
            ),
          ),
        ListTile(
          leading: const Icon(Icons.create_new_folder),
          title: Text(l.addFolder),
          onTap: () => addFolderAndScan(ref),
        ),
        ListTile(
          leading: const Icon(Icons.refresh),
          title: Text(l.rescanNow),
          onTap: () => scanWithPermission(ref),
        ),
        if (missing.isNotEmpty)
          ListTile(
            leading: const Icon(Icons.report_problem_outlined),
            title: Text(l.missingTracksCount(missing.length)),
            onTap: () => LibraryCheckScreen.open(
              context,
              ref,
              section: LibraryCheckSection.missing,
            ),
          ),
      ],
    ),
    SettingsGroup(
      title: l.storageGroupTitle,
      children: [
        if (kEnableYoutube)
          ListTile(
            leading: const Icon(Icons.storage_rounded),
            title: Text(l.storageWhere),
            subtitle: Text(
              storageMode == StorageMode.device
                  ? l.onboardingStorageDeviceHint
                  : l.onboardingStorageStreamHint,
            ),
            trailing: Text(
              storageMode == StorageMode.device
                  ? l.storageModeDevice
                  : l.storageModeStream,
            ),
            onTap: () async {
              final m = await showChoiceDialog<StorageMode>(
                context,
                title: l.storageWhere,
                options: [
                  (value: StorageMode.device, label: l.storageModeDevice),
                  (value: StorageMode.stream, label: l.storageModeStream),
                ],
                current: storageMode,
              );
              if (m != null) {
                ref
                    .read(settingsProvider.notifier)
                    .update((c) => c.copyWith(storageMode: m));
              }
            },
          ),
        const StreamCacheTile(),
        const OfflineTiles(),
        const QualityTile(stream: true),
        const FreeSpaceTile(),
      ],
    ),
    SettingsGroup(
      title: l.cleanupSection,
      children: cleanupTiles(context, ref),
    ),
  ];
}

