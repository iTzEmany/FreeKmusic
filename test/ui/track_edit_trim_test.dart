import 'dart:io';

import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/providers/tag_backup_providers.dart';
import 'package:codecore/services/tags/tag_writer.dart';
import 'package:codecore/ui/screens/track_edit_dialog.dart';
import 'package:codecore/ui/widgets/trim_sheet.dart';
import 'package:drift/drift.dart' show Value;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/temp_dir.dart';

Future<void> _settle(WidgetTester tester) async {
  // fixed wait: the in-memory DB answers in real time
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 120)));
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  late Harness h;

  // Track 0 lasts 3:05 (185000 ms), file never touched: tag writing is blocked so any write would show.
  Future<void> open(WidgetTester tester, {int? start, int? end}) async {
    tester.view.physicalSize = const Size(700, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    h = await Harness.create(tester, tracks: 1);
    await (h.db.update(h.db.tracks)).write(TracksCompanion(trimStartMs: Value(start), trimEndMs: Value(end)));
    final t0 = (await tester.runAsync(() => h.db.select(h.db.tracks).getSingle()))!;
    await h.pump(
      tester,
      Builder(
        builder: (c) => TextButton(
          onPressed: () => showTrackEditDialog(c, t0),
          child: const Text('open'),
        ),
      ),
      extraOverrides: [tagWritableProvider('/m/t0.mp3').overrideWith((ref) async => TagWriteReason.unsupported)],
    );
    await _settle(tester);
    await tester.tap(find.text('open'));
    await _settle(tester);
  }

  Future<Track> row() => h.db.select(h.db.tracks).getSingle();
  Finder field(String label) => find.byWidgetPredicate((w) => w is TextField && w.decoration?.labelText == label);

  testWidgets('0:35 and 2:50 save as milliseconds; the dialog closes', (tester) async {
    await open(tester);
    await tester.enterText(field('Inizio'), '0:35');
    await tester.enterText(field('Fine'), '2:50');
    await tester.pump();
    expect(find.textContaining('Parte suonata: 2:15'), findsOneWidget);
    await tester.tap(find.text('Salva'));
    await _settle(tester);
    final t = await row();
    expect((t.trimStartMs, t.trimEndMs), (35000, 170000));
    expect(t.trimUpdatedAt, isNotNull);
    expect(find.text('Salva'), findsNothing);
    await h.dispose(tester);
  });

  testWidgets('saving a trim leaves the audio file and its tags untouched (R-399)', (tester) async {
    final dir = tempDir('fkm_trim_');
    final f = File('${dir.path}/a.mp3')..writeAsBytesSync(List.filled(64, 7));
    final before = f.lastModifiedSync();
    await open(tester);
    await h.db.update(h.db.tracks).write(TracksCompanion(path: Value(f.path)));
    await tester.enterText(field('Inizio'), '0:10');
    await tester.tap(find.text('Salva'));
    await _settle(tester);
    expect((await row()).trimStartMs, 10000);
    expect(f.lastModifiedSync(), before);
    expect(f.readAsBytesSync(), List.filled(64, 7));
    await h.dispose(tester);
  });

  testWidgets('bad text, past the end and under 5 s are refused on the field, nothing saved', (tester) async {
    await open(tester);
    await tester.enterText(field('Fine'), 'abc');
    await tester.tap(find.text('Salva'));
    await _settle(tester);
    expect(find.text('Scrivi il tempo come m:ss, per esempio 3:50'), findsOneWidget);

    await tester.enterText(field('Fine'), '3:10');
    await tester.tap(find.text('Salva'));
    await _settle(tester);
    expect(find.text('Oltre la fine del file (3:05)'), findsOneWidget);

    await tester.enterText(field('Fine'), '');
    await tester.enterText(field('Inizio'), '3:02');
    await tester.tap(find.text('Salva'));
    await _settle(tester);
    expect(find.text('Restano meno di 5 secondi'), findsOneWidget);

    await tester.enterText(field('Inizio'), '0:10');
    await tester.enterText(field('Fine'), '0:15');
    await tester.tap(find.text('Salva'));
    await _settle(tester);
    final t = await row();
    expect((t.trimStartMs, t.trimEndMs), (10000, 15000), reason: '5 s exactly is accepted');
    await h.dispose(tester);
  });

  testWidgets('empty fields save no trim; «Ripristina intero» clears both points', (tester) async {
    await open(tester, start: 35000, end: 170000);
    expect(tester.widget<TextField>(field('Inizio')).controller!.text, '0:35');
    await tester.tap(find.text('Ripristina intero'));
    await _settle(tester);
    final t = await row();
    expect((t.trimStartMs, t.trimEndMs), (null, null));
    expect(tester.widget<TextField>(field('Inizio')).controller!.text, '');
    expect(find.text('Ripristina intero'), findsNothing);
    await h.dispose(tester);
  });

  testWidgets('restore then retype the same points saves them', (tester) async {
    await open(tester, start: 35000, end: 170000);
    await tester.tap(find.text('Ripristina intero'));
    await _settle(tester);
    await tester.enterText(field('Inizio'), '0:35');
    await tester.enterText(field('Fine'), '2:50');
    await tester.tap(find.text('Salva'));
    await _settle(tester);
    final t = await row();
    expect((t.trimStartMs, t.trimEndMs), (35000, 170000));
    await h.dispose(tester);
  });

  testWidgets('start 0:00 and an end at the file length trim nothing', (tester) async {
    await open(tester);
    await tester.enterText(field('Inizio'), '0:00');
    await tester.enterText(field('Fine'), '3:05');
    await tester.tap(find.text('Salva'));
    await _settle(tester);
    final t = await row();
    expect((t.trimStartMs, t.trimEndMs), (null, null));
    await h.dispose(tester);
  });

  testWidgets('an episode has no trim fields', (tester) async {
    tester.view.physicalSize = const Size(700, 1200);
    h = await Harness.create(tester, tracks: 1);
    await (h.db.update(h.db.tracks)).write(const TracksCompanion(kind: Value(1)));
    final t0 = (await tester.runAsync(() => h.db.select(h.db.tracks).getSingle()))!;
    await h.pump(
      tester,
      Builder(
        builder: (c) => TextButton(
          onPressed: () => showTrackEditDialog(c, t0),
          child: const Text('open'),
        ),
      ),
    );
    await _settle(tester);
    await tester.tap(find.text('open'));
    await _settle(tester);
    expect(find.text('Inizio'), findsNothing);
    await h.dispose(tester);
  });

  testWidgets('the editor opens on the typed, unsaved points and leaves them when cancelled', (tester) async {
    await open(tester);
    await tester.enterText(field('Inizio'), '0:20');
    await tester.tap(find.text('Apri editor'));
    await _settle(tester);
    expect(find.descendant(of: find.byType(TrimSheet), matching: find.text('0:20')), findsWidgets);
    await tester.tap(find.descendant(of: find.byType(TrimSheet), matching: find.text('Annulla')));
    await _settle(tester);
    expect(tester.widget<TextField>(field('Inizio')).controller!.text, '0:20');
    await h.dispose(tester);
  });

  testWidgets('no «Apri editor» on a track of unknown length', (tester) async {
    tester.view.physicalSize = const Size(700, 1200);
    addTearDown(tester.view.reset);
    h = await Harness.create(tester, tracks: 1);
    await h.db.update(h.db.tracks).write(const TracksCompanion(durationMs: Value(0)));
    final t0 = (await tester.runAsync(() => h.db.select(h.db.tracks).getSingle()))!;
    await h.pump(tester, Builder(builder: (c) => TextButton(onPressed: () => showTrackEditDialog(c, t0), child: const Text('open'))));
    await _settle(tester);
    await tester.tap(find.text('open'));
    await _settle(tester);
    expect(find.text('Inizio'), findsWidgets);
    expect(find.text('Apri editor'), findsNothing);
    await h.dispose(tester);
  });
}
