import 'dart:io';

import 'package:codecore/services/backup/restore_service.dart' show RestoreException;
import 'package:codecore/ui/screens/database_error_app.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

// D-892: a database that does not open shows a screen instead of a blank window; from there a backup can be
// staged for the next start (the current file is kept aside as *.before-restore by applyPendingRestore).
void main() {
  Future<void> pump(WidgetTester tester, Widget app) async {
    await tester.pumpWidget(app);
    await tester.pumpAndSettle();
  }

  testWidgets('a newer database: reinstall the newer version or restore a backup', (tester) async {
    await pump(tester, const DatabaseErrorApp(newer: true));
    expect(find.text('Library from a newer version'), findsOneWidget);
    expect(find.textContaining('Reinstall the newer version or restore a backup'), findsOneWidget);
    expect(find.text('Restore from backup'), findsOneWidget);
  });

  testWidgets('any other failure: a generic message, the error text and the same advice', (tester) async {
    await pump(tester, DatabaseErrorApp(newer: false, error: StateError('disk I/O error')));
    expect(find.text('The library could not be opened'), findsOneWidget);
    expect(find.textContaining('reinstall the latest version or restore a backup'), findsOneWidget);
    expect(find.textContaining('disk I/O error'), findsOneWidget);
    expect(find.text('Restore from backup'), findsOneWidget);
  });

  testWidgets('a picked backup is staged and the user is told to reopen the app', (tester) async {
    File? staged;
    await pump(tester, DatabaseErrorApp(
      newer: true,
      pickBackup: () async => File('/x/backup.zip'),
      stageBackup: (f) async => staged = f,
    ));
    await tester.tap(find.text('Restore from backup'));
    await tester.pumpAndSettle();
    expect(staged?.path, '/x/backup.zip');
    expect(find.text('Ready: close the app and open it again to finish the restore.'), findsOneWidget);
  });

  testWidgets('a file that is no usable backup is refused; no pick does nothing', (tester) async {
    File? picked = File('/x/notes.zip');
    await pump(tester, DatabaseErrorApp(
      newer: true,
      pickBackup: () async => picked,
      stageBackup: (f) async => throw const RestoreException('backup from a newer app'),
    ));
    await tester.tap(find.text('Restore from backup'));
    await tester.pumpAndSettle();
    expect(find.text('This file is not a FreeKmusic backup I can read.'), findsOneWidget);

    picked = null;
    await tester.tap(find.text('Restore from backup'));
    await tester.pumpAndSettle();
    expect(find.text('This file is not a FreeKmusic backup I can read.'), findsOneWidget, reason: 'unchanged');
  });
}
