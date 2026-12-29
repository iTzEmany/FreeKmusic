import 'dart:async';

import 'package:codecore/providers/import_providers.dart';
import 'package:codecore/services/import/imported_playlist.dart';
import 'package:codecore/services/import/playlist_import_service.dart';
import 'package:codecore/ui/screens/import/import_preview_dialog.dart';
import 'package:codecore/data/repositories/import_repository.dart';
import 'package:codecore/data/repositories/playlist_repository.dart';
import 'package:codecore/providers/youtube_providers.dart';
import 'package:codecore/services/online/ytdlp/download_index.dart';
import 'package:codecore/ui/screens/import/import_plan_screen.dart';
import 'package:drift/drift.dart' show Value;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';

const _candidates =
    '[{"id":"a","title":"Song 0","channel":"Band - Topic","durationSec":200,"score":0.95},'
    '{"id":"b","title":"Song 0 (Live)","channel":"Band","durationSec":260,"score":0.6}]';

/// The start waits for the test to let it go.
class _FakeService implements PlaylistImportService {
  final calls = <String>[];
  final gate = Completer<void>();

  @override
  Future<void> skip(int importId, int rowIndex) async => calls.add('skip $rowIndex');

  @override
  Future<int> startPlanned(int importId) async {
    calls.add('start');
    await gate.future;
    return 1;
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

void main() {
  testWidgets('doubtful songs on top on screen only; «Scarica» starts and closes once', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester);
    late int iid;
    await tester.runAsync(() async {
      final pid = await PlaylistRepository(h.db).create('Mood');
      final imports = ImportRepository(h.db);
      iid = await imports.create(playlistId: pid, sourceName: 'Mood', rows: [
        for (var n = 0; n < 3; n++)
          ImportRow(index: n, title: 'Song $n', artists: const ['Band'], durationMs: n == 1 ? 120000 : 200000),
      ]);
      for (var n = 0; n < 3; n++) {
        await imports.setItem(iid, n,
            status: ImportItemStatus.planned,
            videoId: const Value('a'),
            candidates: Value('[{"id":"a","title":"Found $n","channel":"Band","durationSec":200,"score":0.95}]'),
            score: const Value(0.95));
      }
      await imports.setStatus(iid, ImportStatus.paused);
    });
    final svc = _FakeService();
    await h.pump(
      tester,
      Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => Navigator.of(context)
                .push(MaterialPageRoute<void>(builder: (_) => ImportPlanScreen(importId: iid, reviewPage: (_) => const SizedBox()))),
            child: const Text('open'),
          ),
        ),
      ),
      textScale: 2,
      extraOverrides: [
        playlistImportServiceProvider.overrideWithValue(svc),
        downloadIndexProvider.overrideWith(
            (ref) async => DownloadIndex(DownloadIndex.defaultFile(h.coversDir.path))),
      ],
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('3 brani scelti, 1 da controllare'), findsOneWidget);
    expect(find.text('80 s più lungo'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Found 1')).dy,
      lessThan(tester.getTopLeft(find.byType(Checkbox).at(1)).dy),
      reason: 'the doubtful song in the middle comes first',
    );

    await tester.tap(find.text('Scarica 3 brani'));
    await tester.tap(find.text('Scarica 3 brani'));
    await tester.pump();
    expect(svc.calls, ['start']);
    svc.gate.complete();
    await tester.pumpAndSettle();
    expect(find.text('open'), findsOneWidget);
    expect(find.byType(ImportPlanScreen), findsNothing);
    final rows = await tester.runAsync(() => ImportRepository(h.db).items(iid));
    expect([for (final r in rows!) r.title], ['Song 0', 'Song 1', 'Song 2']);
    await h.dispose(tester);
  });

  testWidgets('a sync preview that fails is said, not left on «checking» (F-1899)', (tester) async {
    final h = await Harness.create(tester);
    await h.pump(
      tester,
      ImportPreviewDialog(
        csv: const ImportedPlaylist(name: 'Mood', rows: [ImportRow(index: 0, title: 'T', artists: ['A'])]),
        known: 0,
        existing: const {1: 'Mood'},
        syncPreview: (_) async => throw StateError('boom'),
      ),
    );
    await tester.ensureVisible(find.text('Sincronizza'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sincronizza'));
    await tester.pumpAndSettle();
    expect(find.text('Non riesco a controllare le differenze'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('plan screen lists the chosen video, switches it and starts',
      (tester) async {
    tester.view.physicalSize = const Size(600, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester);
    late int iid;
    await tester.runAsync(() async {
      final pid = await PlaylistRepository(h.db).create('Mood');
      final imports = ImportRepository(h.db);
      iid = await imports.create(playlistId: pid, sourceName: 'Mood', rows: [
        const ImportRow(
            index: 0, title: 'Song 0', artists: ['Band'], durationMs: 200000),
      ]);
      await imports.setItem(iid, 0,
          status: ImportItemStatus.planned,
          videoId: const Value('a'),
          candidates: const Value(_candidates),
          score: const Value(0.95));
      await imports.setStatus(iid, ImportStatus.paused);
    });
    await h.pump(tester, ImportPlanScreen(importId: iid, reviewPage: (_) => const SizedBox()), extraOverrides: [
      downloadIndexProvider.overrideWith((ref) async => DownloadIndex(
          DownloadIndex.defaultFile(h.coversDir.path))),
    ]);
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Abbinamenti'), findsOneWidget);
    expect(find.text('Song 0'), findsOneWidget);
    expect(find.text('Band, 3:20'), findsOneWidget, reason: 'no «Topic», no score');
    expect(find.text('Coincide'), findsOneWidget);
    expect(find.text('1 brano scelto'), findsOneWidget);
    expect(find.text('Scarica 1 brano'), findsOneWidget);

    expect(
      tester.getSemantics(find.byType(Checkbox)),
      matchesSemantics(
        label: 'Song 0, Band',
        hasCheckedState: true,
        isChecked: true,
        hasEnabledState: true,
        isEnabled: true,
        isFocusable: true,
        hasTapAction: true,
        hasFocusAction: true,
      ),
    );
    await tester.tap(find.byKey(const ValueKey('plan-deselect-all')));
    await tester.pump();
    expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isFalse);
    expect(find.text('Scarica 0 brani'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('plan-select-all')));
    await tester.pump();
    expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isTrue);

    await tester.tap(find.byTooltip('Altri risultati per Song 0'));
    await tester.pumpAndSettle();
    expect(find.text('Song 0 (Live)'), findsOneWidget);
    expect(find.text('Versione live, 60 s più lungo'), findsOneWidget);
    await tester.tap(find.text('Song 0 (Live)'));
    await tester.pump(const Duration(milliseconds: 300));
    final chosen =
        await tester.runAsync(() => ImportRepository(h.db).item(iid, 0));
    expect(chosen!.videoId, 'b');
    await h.dispose(tester);
  });

  testWidgets('plan screen builds only the visible rows of 5000 (F-401)',
      (tester) async {
    tester.view.physicalSize = const Size(600, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester);
    late int iid;
    await tester.runAsync(() async {
      final pid = await PlaylistRepository(h.db).create('Big');
      iid = await ImportRepository(h.db).create(
        playlistId: pid,
        sourceName: 'Big',
        planFirst: true,
        rows: [
          for (var n = 0; n < 5000; n++)
            ImportRow(
                index: n, title: 'Song $n', artists: const ['Band'], durationMs: 200000),
        ],
        presets: {
          for (var n = 0; n < 5000; n++)
            n: (videoId: 'a', candidates: _candidates, score: 0.95),
        },
      );
      await h.db.customStatement(
          'UPDATE playlist_import_items SET status = ${ImportItemStatus.planned.index}');
      await ImportRepository(h.db).setStatus(iid, ImportStatus.paused);
    });
    await h.pump(tester, ImportPlanScreen(importId: iid, reviewPage: (_) => const SizedBox()), extraOverrides: [
      downloadIndexProvider.overrideWith((ref) async => DownloadIndex(
          DownloadIndex.defaultFile(h.coversDir.path))),
    ]);
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byType(Checkbox), findsWidgets);
    expect(find.byType(Checkbox).evaluate().length, lessThan(40));
    await h.dispose(tester);
  });
}
