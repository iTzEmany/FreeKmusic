import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/platform.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/backup_providers.dart';
import '../../../providers/settings_providers.dart';

/// R-241: the weekly automatic backup. Turning it on asks for the folder (it stays off
/// if none is chosen). In the settings ([onboarding] false) it also shows the folder and
/// the last backup, and lets the folder change.
class AutoBackupTile extends ConsumerWidget {
  const AutoBackupTile({super.key, this.onboarding = false});

  final bool onboarding;

  // Android: a folder picked with the SAF cannot be written with dart:io, so the choice is only
  // the two folders that work (D-883).
  Future<String?> _androidChoice(BuildContext context) => showDialog<String>(
    context: context,
    builder: (c) => SimpleDialog(
      title: Text(c.l10n.autoBackupFolder),
      children: [
        SimpleDialogOption(
          onPressed: () => Navigator.pop(c, ''),
          child: Text(c.l10n.autoBackupFolderMusic),
        ),
        SimpleDialogOption(
          onPressed: () => Navigator.pop(c, kAndroidDocsBackupDir),
          child: Text(c.l10n.autoBackupFolderDocs),
        ),
      ],
    ),
  );

  Future<void> _pick(BuildContext context, WidgetRef ref, {required bool turnOn}) async {
    final path = isAndroid ? await _androidChoice(context) : await FilePicker.getDirectoryPath();
    if (path == null) return;
    ref.read(settingsProvider.notifier).update(
      (s) => s.copyWith(backupFolder: path, autoBackup: turnOn ? true : s.autoBackup),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final on = ref.watch(settingsProvider.select((s) => s.autoBackup));
    final folder = ref.watch(settingsProvider.select((s) => s.backupFolder));
    final last = ref.watch(backupLastAtProvider);
    // The effective folder (Android: one of the two, desktop: picked or the default); '' or the flag
    // when nothing writable was found.
    final shown = ref.watch(backupFolderProvider).value ?? '';
    final noFolder = shown.isEmpty || (isAndroid && ref.watch(autoBackupNoFolderProvider));
    final lastText = last == null ? l.autoBackupNever : DateFormat.yMMMd(l.localeName).format(last);
    final sw = SwitchListTile(
      contentPadding: onboarding ? EdgeInsets.zero : null,
      secondary: onboarding ? null : const Icon(Icons.backup_outlined),
      title: Text(l.autoBackup),
      subtitle: Text(
        onboarding || !on
            ? (isAndroid ? l.autoBackupHintAndroidMusic : l.autoBackupHint)
            // On with no folder the job writes nothing: say what is missing.
            : noFolder
            ? l.autoBackupChooseFolder
            : l.autoBackupSummary(shown, lastText),
      ),
      value: on,
      onChanged: (v) {
        if (!v) {
          ref.read(settingsProvider.notifier).update((s) => s.copyWith(autoBackup: false));
        } else if (!isAndroid && folder.isEmpty) {
          _pick(context, ref, turnOn: true);
        } else {
          ref.read(settingsProvider.notifier).update((s) => s.copyWith(autoBackup: true));
        }
      },
    );
    if (onboarding || !on) return sw;
    return Column(
      children: [
        sw,
        ListTile(
          leading: const Icon(Icons.folder_outlined),
          title: Text(l.autoBackupFolder),
          subtitle: Text(noFolder ? l.autoBackupChooseFolder : shown),
          onTap: () => _pick(context, ref, turnOn: false),
        ),
      ],
    );
  }
}
