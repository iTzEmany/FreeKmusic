import 'package:codecore/core/platform.dart' show debugIsAndroidOverride;
import 'package:codecore/providers/backup_providers.dart';
import 'package:codecore/providers/settings_providers.dart';
import 'package:codecore/ui/screens/settings/auto_backup_tile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';

void main() {
  Future<(Harness, ProviderContainer)> open(WidgetTester t) async {
    debugIsAndroidOverride = true;
    addTearDown(() => debugIsAndroidOverride = null);
    t.view.physicalSize = const Size(800, 1200);
    addTearDown(t.view.resetPhysicalSize);
    final h = await Harness.create(t);
    await h.pump(t, const Scaffold(body: AutoBackupTile()));
    final c = ProviderScope.containerOf(t.element(find.byType(AutoBackupTile)));
    c.read(settingsProvider.notifier).update((s) => s.copyWith(autoBackup: true, backupFolder: ''));
    await t.pumpAndSettle();
    return (h, c);
  }

  testWidgets('Android: the default folder is shown; the choice is Music or Documents, no system picker', (t) async {
    final (h, c) = await open(t);
    expect(find.textContaining('Music/FreeKmusic/Backup'), findsWidgets);
    await t.tap(find.text('Cartella del backup'));
    await t.pumpAndSettle();
    expect(find.text('Musica/FreeKmusic/Backup'), findsOneWidget);
    await t.tap(find.text('Documenti/FreeKmusic'));
    await t.pumpAndSettle();
    expect(c.read(settingsProvider).backupFolder, kAndroidDocsBackupDir);
    expect(find.textContaining('Documents/FreeKmusic'), findsWidgets);
    await h.dispose(t);
  });

  testWidgets('Android: an unusable folder (the flag a failed run sets) shows «Scegli dove salvarlo»', (t) async {
    final (h, c) = await open(t);
    c.read(autoBackupNoFolderProvider.notifier).set(true);
    await t.pumpAndSettle();
    expect(find.text('Scegli dove salvarlo'), findsWidgets);
    await h.dispose(t);
  });
}
