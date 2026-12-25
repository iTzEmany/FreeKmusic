import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../../../core/app_log.dart';
import '../../../l10n/l10n_ext.dart';
import 'registry/setting_key.dart';
import '../../../providers/backup_ops.dart';
import '../../../services/backup/backup_service.dart';
import '../../../services/backup/restore_service.dart';
import '../../../services/export/save_file.dart';
import '../../widgets/confirm.dart';
import '../import/import_flow.dart';
import '../move/move_screens.dart';
import '../playlists/export_dialog.dart';
import 'merge_report_dialog.dart';
import 'restore_dialog.dart';
import '../../widgets/show_msg.dart';
import '../../theme/tokens.dart';

/// «Crea backup» and «Ripristina da backup».
List<Widget> backupTiles(BuildContext context, WidgetRef ref) => [
  setting('B2', const BackupCreateTile()),
  setting('B3', const BackupRestoreTile()),
  Padding(
    padding: const EdgeInsets.fromLTRB(CcDims.gap16, 0, CcDims.gap16, CcDims.gap8),
    child: Text(context.l10n.backupContents, style: Theme.of(context).textTheme.bodySmall),
  ),
];

/// «Esporta/Importa playlist»: their own group, apart from the backup paragraph (F-1422).
List<Widget> playlistFileTiles(BuildContext context, WidgetRef ref) => [
  setting('B4', const PlaylistExportTile()),
  setting('B5', const PlaylistImportTile()),
];

class BackupCreateTile extends ConsumerWidget {
  const BackupCreateTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => ListTile(
    leading: const Icon(Icons.backup_outlined),
    title: Text(context.l10n.backupCreate),
    subtitle: Text(context.l10n.backupCreateHint),
    onTap: () => _create(context, ref),
  );
}

class BackupRestoreTile extends ConsumerWidget {
  const BackupRestoreTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => ListTile(
    leading: const Icon(Icons.settings_backup_restore_rounded),
    title: Text(context.l10n.backupRestore),
    subtitle: Text(context.l10n.backupRestoreHint),
    onTap: () => _restore(context, ref),
  );
}

class PlaylistExportTile extends ConsumerWidget {
  const PlaylistExportTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => ListTile(
    leading: const Icon(Icons.library_music_outlined),
    title: Text(context.l10n.backupExportPlaylists),
    subtitle: Text(context.l10n.backupExportPlaylistsHint),
    onTap: () => exportAllPlaylistsFlow(context, ref),
  );
}

class PlaylistImportTile extends ConsumerWidget {
  const PlaylistImportTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => ListTile(
    leading: const Icon(Icons.upload_file_rounded),
    title: Text(context.l10n.backupImportPlaylists),
    subtitle: Text(context.l10n.backupImportPlaylistsHint),
    onTap: () => startCsvImport(context, ref),
  );
}

/// «Trasloco»: opens the move to another device.
class MoveTile extends StatelessWidget {
  const MoveTile({super.key});

  @override
  Widget build(BuildContext context) => ListTile(
    leading: const Icon(Icons.swap_horiz_rounded),
    title: Text(context.l10n.moveSection),
    subtitle: Text(context.l10n.moveSectionHint),
    onTap: () => Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const MoveRolesScreen()),
    ),
  );
}

Future<void> _create(BuildContext context, WidgetRef ref) async {
  final l = context.l10n;
  final nav = Navigator.of(context, rootNavigator: true);
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => PopScope(
      canPop: false,
      child: AlertDialog(content: Row(children: [
        const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2)),
        const SizedBox(width: CcDims.gap16),
        Expanded(child: Text(l.backupCreating)),
      ])),
    ),
  );
  File? tmp;
  String msg;
  try {
    final name = BackupService.fileName(DateTime.now());
    tmp = File(p.join((await Directory.systemTemp.createTemp('codecore-save')).path, name));
    await ref.read(backupOpsProvider).create(tmp.path);
    nav.pop();
    final saved = await saveFileAt(name, tmp.path, mimeType: 'application/zip');
    if (!saved) return;
    msg = l.backupSaved;
  } on Object catch (e, st) {
    AppLog.e('backup failed', e, st);
    if (nav.canPop()) nav.pop();
    msg = l.backupFailed;
  } finally {
    try {
      tmp?.parent.deleteSync(recursive: true);
    } on FileSystemException catch (e) {
      AppLog.w('backup temp not removed', e);
    }
  }
  if (!context.mounted) return;
  showMsg(context, msg);
}

Future<void> _restore(BuildContext context, WidgetRef ref) async {
  final l = context.l10n;
  final picked = await FilePicker.pickFiles();
  final path = picked.isEmpty ? null : picked.first.path;
  if (path == null) return;
  if (!context.mounted) return;
  if (!path.toLowerCase().endsWith('.zip')) return showMsg(context, l.restoreNotBackup);
  try {
    final plan = await ref.read(backupOpsProvider).inspect(File(path));
    if (!context.mounted) return;
    final choice = await showDialog<RestoreChoice>(context: context, builder: (_) => RestoreDialog(plan: plan));
    if (choice == null || !context.mounted) return;
    if (choice == RestoreChoice.replace) {
      final ok = await showConfirm(context,
          title: l.restoreReplaceConfirmTitle,
          body: l.restoreReplaceConfirmBody,
          confirmLabel: l.restoreReplaceGo,
          destructive: true);
      if (!ok) return;
      await ref.read(backupOpsProvider).stageReplace(File(path));
      if (!context.mounted) return;
      await showRestartDialog(context, ref);
    } else {
      final report = await ref.read(backupOpsProvider).merge(File(path));
      if (!context.mounted) return;
      await showMergeReport(context, report);
    }
  } on RestoreException catch (e) {
    AppLog.w('restore refused', e);
    if (!context.mounted) return;
    showMsg(context, restoreRefusedMessage(l, e));
  } on Object catch (e, st) {
    AppLog.e('restore failed', e, st);
    if (!context.mounted) return;
    showMsg(context, l.restoreFailed);
  }
}
