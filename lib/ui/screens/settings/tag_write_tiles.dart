import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/l10n_ext.dart';
import 'registry/setting_key.dart';
import '../../../providers/settings_providers.dart';
import '../../../providers/tag_backup_providers.dart';
import '../cleanup/tag_backups_screen.dart';
import '../../widgets/confirm.dart';

/// «Write edits into the files» (with its warning) and «Tag backups».
List<Widget> tagWriteTiles(BuildContext context, WidgetRef ref) => [
  setting('L16', const WriteTagsTile()),
  setting('L17', const WriteTagsAfterDownloadTile()),
  setting('L18', const TagBackupsTile()),
];

class WriteTagsTile extends ConsumerWidget {
  const WriteTagsTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    Future<void> toggle(bool v) async {
      if (v) {
        final ok = await showConfirm(
          context,
          title: l.writeTagsWarnTitle,
          body: l.writeTagsWarnBody,
          confirmLabel: l.writeTagsEnable,
        );
        if (!ok) return;
      }
      ref
          .read(settingsProvider.notifier)
          .update((c) => c.copyWith(writeTagsToFiles: v));
    }

    return SwitchListTile(
      secondary: const Icon(Icons.edit_note_rounded),
      title: Text(l.writeTagsToFiles),
      subtitle: Text(l.writeTagsToFilesHint),
      value: ref.watch(settingsProvider.select((s) => s.writeTagsToFiles)),
      onChanged: toggle,
    );
  }
}

class WriteTagsAfterDownloadTile extends ConsumerWidget {
  const WriteTagsAfterDownloadTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => SwitchListTile(
    secondary: const Icon(Icons.download_done_rounded),
    title: Text(context.l10n.writeTagsAfterDownload),
    subtitle: Text(context.l10n.writeTagsAfterDownloadHint),
    value: ref.watch(settingsProvider.select((s) => s.writeTagsAfterDownload)),
    onChanged: (v) => ref
        .read(settingsProvider.notifier)
        .update((c) => c.copyWith(writeTagsAfterDownload: v)),
  );
}

class TagBackupsTile extends ConsumerWidget {
  const TagBackupsTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => ListTile(
    leading: const Icon(Icons.history_rounded),
    title: Text(context.l10n.tagBackupsCount(ref.watch(tagBackupsProvider).value?.length ?? 0)),
    onTap: () => Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const TagBackupsScreen()),
    ),
  );
}
