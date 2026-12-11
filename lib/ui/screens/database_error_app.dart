import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app_log.dart';
import '../../core/paths.dart';
import '../../data/db/app_database.dart';
import '../../l10n/app_localizations.dart';
import '../../services/backup/restore_service.dart';
import 'settings/restore_dialog.dart' show restoreRefusedMessage;
import '../theme/tokens.dart';

/// Opens (and migrates) [db] at start-up. Null when it opened; otherwise the screen to show instead of the app
/// (D-892): nothing else starts, so nothing writes to the file.
Future<Widget?> databaseErrorScreen(AppDatabase db) async {
  try {
    await db.customSelect('SELECT 1').get();
    return null;
  } on Object catch (e, st) {
    final newer = db.newerSchema != null;
    AppLog.e(newer ? 'database from a newer app: not opened' : 'database could not be opened', e, st);
    return DatabaseErrorApp(newer: newer, error: newer ? null : e);
  }
}

Future<File?> _pickBackup() async {
  final picked = await FilePicker.pickFiles();
  final path = picked.isEmpty ? null : picked.first.path;
  return path == null ? null : File(path);
}

/// The full restore of «Sostituisci tutto»: applyPendingRestore applies it at the next start and keeps the
/// current database as `*.before-restore`. A backup from a newer app, or no backup, throws [RestoreException].
Future<void> _stageBackup(File zip) async {
  await inspectBackup(zip, deviceId: '', schemaVersion: kSchemaVersion);
  await stageFullRestore(zip, await restoreStagingDir());
}

/// Shown instead of the app when the database did not open: written by a newer version ([newer]) or any other
/// failure ([error]). From here a backup can be staged for the next start.
class DatabaseErrorApp extends StatefulWidget {
  const DatabaseErrorApp({
    super.key,
    required this.newer,
    this.error,
    this.pickBackup = _pickBackup,
    this.stageBackup = _stageBackup,
  });

  final bool newer;
  final Object? error;
  final Future<File?> Function() pickBackup;
  final Future<void> Function(File zip) stageBackup;

  @override
  State<DatabaseErrorApp> createState() => _DatabaseErrorAppState();
}

class _DatabaseErrorAppState extends State<DatabaseErrorApp> {
  String? _status;

  Future<void> _restore(AppLocalizations l) async {
    final zip = await widget.pickBackup();
    if (zip == null) return;
    String status;
    try {
      await widget.stageBackup(zip);
      status = l.restoreRestartNeeded;
    } on RestoreException catch (e) {
      AppLog.w('restore refused', e);
      status = restoreRefusedMessage(l, e);
    } on Object catch (e, st) {
      AppLog.e('restore failed', e, st);
      status = l.restoreFailed;
    }
    if (mounted) setState(() => _status = status);
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Builder(
      builder: (context) {
        final l = AppLocalizations.of(context);
        return Scaffold(
          body: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(CcDims.gap24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(widget.newer ? Icons.update : Icons.error_outline, size: 48),
                    const SizedBox(height: CcDims.gap16),
                    Text(
                      widget.newer ? l.newerDatabaseTitle : l.databaseErrorTitle,
                      style: Theme.of(context).textTheme.titleLarge,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: CcDims.gap12),
                    Text(widget.newer ? l.newerDatabaseBody : l.databaseErrorBody, textAlign: TextAlign.center),
                    if (widget.error != null) ...[
                      const SizedBox(height: CcDims.gap12),
                      SelectableText('${widget.error}', textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall),
                    ],
                    const SizedBox(height: CcDims.gap20),
                    FilledButton(onPressed: () => _restore(l), child: Text(l.backupRestore)),
                    if (_status != null) ...[
                      const SizedBox(height: CcDims.gap12),
                      Text(_status!, textAlign: TextAlign.center),
                    ],
                  ],
                ),
              ),
            ),
          ),
        );
      },
    ),
  );
}
