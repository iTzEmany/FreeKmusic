import 'package:codecore/ui/screens/move/move_summary.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';

void main() {
  testWidgets(
    'summary: the counts, and the unreadable file listed with its reason (R-378, R135)',
    (tester) async {
      final h = await Harness.create(tester);
      await h.pump(
        tester,
        const Scaffold(
          body: MoveSummaryView(
            tracks: 4812,
            playlists: 63,
            copied: 4809,
            skipped: 3,
            issues: [
              (name: 'Notte a Ponente.flac', code: 'unreadable'),
              (name: 'b.mp3', code: 'hashMismatch'),
              (name: 'c.mp3', code: 'renamedRefused'),
              (name: 'd.mp3', code: 'noSpace'),
            ],
          ),
        ),
      );
      expect(find.text('63 playlist'), findsOneWidget);
      expect(find.text('4809 file copiati'), findsOneWidget);
      expect(find.text('3 file saltati'), findsOneWidget);
      expect(find.text('File non copiati o rinominati'), findsNothing);
      expect(find.text('Non copiati o rinominati'), findsOneWidget);
      expect(
        find.text('Notte a Ponente.flac: non letto dal vecchio dispositivo'),
        findsOneWidget,
      );
      expect(
        find.text('b.mp3: contenuto diverso dopo il trasferimento'),
        findsOneWidget,
      );
      expect(
        find.text('c.mp3: rinominato: il file system rifiutava il nome'),
        findsOneWidget,
      );
      expect(find.text('d.mp3: spazio esaurito'), findsOneWidget);
      await h.dispose(tester);
    },
  );

  testWidgets('summary: no list when nothing was skipped', (tester) async {
    final h = await Harness.create(tester);
    await h.pump(
      tester,
      const Scaffold(
        body: MoveSummaryView(
          tracks: 1,
          playlists: 1,
          copied: 1,
          skipped: 0,
          issues: [],
        ),
      ),
    );
    expect(find.text('1 brano'), findsOneWidget);
    expect(find.text('Non copiati o rinominati'), findsNothing);
    await h.dispose(tester);
  });
}
