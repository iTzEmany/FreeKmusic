import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/settings/settings_store.dart' show StorageMode;
import '../../../l10n/l10n_ext.dart';
import '../../../providers/folder_actions.dart';
import '../../../providers/library_providers.dart';
import '../../../providers/permission_providers.dart';
import '../../../providers/settings_providers.dart';
import '../../widgets/choice_dialog.dart';
import '../library/folders_sheet.dart';

/// Only while the audio permission is missing.
class AudioPermissionTile extends ConsumerWidget {
  const AudioPermissionTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(audioPermissionProvider)) return const SizedBox.shrink();
    return ListTile(
      leading: const Icon(Icons.lock_outline),
      title: Text(context.l10n.audioPermissionBanner),
      trailing: TextButton(
        onPressed: ref.read(audioPermissionProvider.notifier).grant,
        child: Text(context.l10n.grantPermission),
      ),
    );
  }
}

/// The scanned folders, each with «Rimuovi».
class ScannedFoldersTile extends ConsumerWidget {
  const ScannedFoldersTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final folders = ref.watch(foldersProvider).value ?? const [];
    return Column(
      children: [
        for (final f in folders)
          ListTile(
            leading: const Icon(Icons.folder),
            title: Text(f.path, maxLines: 1, overflow: TextOverflow.ellipsis),
            trailing: IconButton(
              tooltip: context.l10n.removeFolder,
              icon: const Icon(Icons.delete_outline),
              onPressed: () => confirmRemoveFolder(context, ref, f.id),
            ),
          ),
      ],
    );
  }
}

class AddFolderTile extends ConsumerWidget {
  const AddFolderTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => ListTile(
    leading: const Icon(Icons.create_new_folder),
    title: Text(context.l10n.addFolder),
    onTap: () => addFolderAndScan(ref),
  );
}

class RescanTile extends ConsumerWidget {
  const RescanTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => ListTile(
    leading: const Icon(Icons.refresh),
    title: Text(context.l10n.rescanNow),
    onTap: () => scanWithPermission(ref),
  );
}

class StorageModeTile extends ConsumerWidget {
  const StorageModeTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final storageMode = ref.watch(settingsProvider.select((s) => s.storageMode));
    return ListTile(
      leading: const Icon(Icons.storage_rounded),
      title: Text(l.storageWhere),
      subtitle: Text(
        storageMode == StorageMode.device ? l.onboardingStorageDeviceHint : l.onboardingStorageStreamHint,
      ),
      trailing: Text(storageMode == StorageMode.device ? l.storageModeDevice : l.storageModeStream),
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
          ref.read(settingsProvider.notifier).update((c) => c.copyWith(storageMode: m));
        }
      },
    );
  }
}
