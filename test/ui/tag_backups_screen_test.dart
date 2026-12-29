import 'dart:io';

import 'package:codecore/providers/library_providers.dart';
import 'package:codecore/services/tags/tag_backups.dart';
import 'package:codecore/ui/screens/cleanup/tag_backups_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/wait_until.dart';

class _Store extends TagBackupStore {
  _Store() : super(Directory.systemTemp, maxCount: 50, maxBytes: 512 << 20);

  @override
  Future<List<TagBackup>> list() async => [
    for (final n in ['1', '2'])
      TagBackup(id: n, path: '/m/$n.mp3', createdAt: DateTime(2026, 10, 19, 12), sizeBytes: 3 << 20),
  ];
}

void main() {
  for (final scale in [1.0, 2.0]) {
    testWidgets('short title, how many and how much, the limits of this device (text $scale)', (t) async {
      t.view.physicalSize = const Size(360, 800);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final h = await Harness.create(t);
      final store = _Store();
      await h.pump(
        t,
        const TagBackupsScreen(),
        textScale: scale,
        extraOverrides: [tagBackupStoreProvider.overrideWith((ref) async => store)],
      );
      await pumpUntil(t, () => find.textContaining('le ultime').evaluate().isNotEmpty);
      expect(find.text('Copie dei file'), findsOneWidget);
      expect(find.text('2 copie, 6,0 MB'), findsOneWidget);
      expect(find.textContaining('le ultime 50, fino a 512 MB'), findsOneWidget);
      await t.scrollUntilVisible(find.text('2.mp3'), 100);
      expect(t.takeException(), isNull);
      expect(find.byTooltip('Altre azioni per 2.mp3'), findsOneWidget);
      await h.dispose(t);
    });
  }
}
