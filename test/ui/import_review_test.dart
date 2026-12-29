import 'package:codecore/core/import_row.dart';
import 'package:codecore/core/online/yt_types.dart';
import 'package:codecore/services/import/playlist_import_service.dart';
import 'package:codecore/data/db/app_database.dart'
    show PlaylistImport, PlaylistImportItem, TracksCompanion;
import 'package:codecore/data/repositories/import_repository.dart';
import 'package:codecore/data/repositories/playlist_repository.dart';
import 'package:codecore/providers/activity_providers.dart';
import 'package:codecore/providers/import_providers.dart';
import 'package:codecore/providers/library_providers.dart' show ScanState;
import 'package:codecore/providers/online_providers.dart' show EnrichJobState;
import 'package:codecore/providers/youtube_providers.dart';
import 'package:codecore/ui/screens/import/import_banner.dart';
import 'package:codecore/ui/screens/import/import_review_screen.dart';
import 'package:drift/drift.dart' show Value;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/fake_youtube.dart';

Future<(int, int)> seed(WidgetTester tester, Harness h) async {
  final playlists = PlaylistRepository(h.db);
  final imports = ImportRepository(h.db);
  late int pid, iid;
  await tester.runAsync(() async {
    pid = await playlists.create('Mood');
    iid = await imports.create(playlistId: pid, sourceName: 'Mood', rows: [
      for (var i = 0; i < 4; i++)
        ImportRow(
            index: i,
            title: 'Song $i',
            artists: const ['Band'],
            durationMs: 200000),
    ]);
    await imports.setItem(iid, 0, status: ImportItemStatus.downloaded);
    await imports.setItem(iid, 1,
        status: ImportItemStatus.review,
        candidates: const Value(
            '[{"id":"a","title":"Song 1 (Live)","channel":"Band","durationSec":207,"score":0.6},'
            '{"id":"b","title":"Song 1","channel":"Other","durationSec":201,"score":0.58}]'));
    await imports.setItem(iid, 2, status: ImportItemStatus.notFound);
    await imports.setStatus(iid, ImportStatus.paused);
  });
  return (pid, iid);
}

class _BrokenYoutube extends FakeYoutube {
  @override
  Future<List<YtResult>> search(String query) async => throw StateError('boom');
}

/// Records what «Da sistemare» asks the engine to do.
class _FakeService implements PlaylistImportService {
  final calls = <String>[];

  @override
  Future<void> download(int importId, int rowIndex, YtResult result) async =>
      calls.add('download $rowIndex ${result.id}');

  @override
  Future<void> retry(int importId) async => calls.add('retry $importId');

  /// One block, still running.
  @override
  Future<List<PlaylistImport>> chainOf(int importId) async => [
        PlaylistImport(
            id: importId,
            playlistId: 1,
            sourceName: 'Mood',
            createdAt: 0,
            status: ImportStatus.running.index,
            sourceKind: 'exportify',
            numberFiles: false,
            linkOnly: false,
            planFirst: false,
            fetchCovers: false),
      ];

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

void main() {
  testWidgets('tapping a candidate downloads it, retry all retries the import', (tester) async {
    tester.view.physicalSize = const Size(600, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester);
    final (_, iid) = await seed(tester, h);
    final svc = _FakeService();
    await h.pump(tester, ImportReviewScreen(importId: iid),
        extraOverrides: [playlistImportServiceProvider.overrideWithValue(svc)]);
    await tester.pump(const Duration(milliseconds: 300));

    await tester.tap(find.text('Song 1 (Live)'));
    await tester.tap(find.text('Riprova tutti'));
    await tester.pump();
    expect(svc.calls, ['download 1 a', 'retry $iid']);
    await h.dispose(tester);
  });

  test('progress counters and activity aggregation, with the estimate', () {
    const imp = ImportProgress(
        id: 3,
        playlistId: 1,
        name: 'Mood',
        total: 10,
        done: 4,
        review: 1,
        missing: 2,
        paused: true,
        eta: Duration(minutes: 18));
    expect(imp.fraction, 0.4);
    final s = buildActivity(
      scan: const ScanState(),
      enrich: const EnrichJobState(),
      downloads: const [],
      outgoing: const [],
      imports: const [imp],
    );
    final a = s.running.single;
    expect(a.kind, ActivityKind.import);
    expect(a.paused, isTrue);
    expect(a.cancellable, isTrue);
    expect(a.ref, isA<ImportRef>().having((r) => r.id, 'id', 3));
    expect(a.eta, const Duration(minutes: 18), reason: 'the estimate is carried');
  });

  testWidgets('review screen lists candidates and not-found rows; skip works',
      (tester) async {
    tester.view.physicalSize = const Size(600, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester);
    final (_, iid) = await seed(tester, h);
    await h.pump(tester, ImportReviewScreen(importId: iid));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('2 brani da sistemare: 1 da scegliere, 1 non trovato'), findsOneWidget);
    expect(find.text('Cercavi'), findsNWidgets(2), reason: 'one card per searched song');
    expect(find.text('Band, 3:20'), findsNWidgets(2));
    expect(find.text('Song 1 (Live)'), findsOneWidget);
    expect(find.text('Other, 3:21'), findsOneWidget);
    expect(find.text('Stessa durata'), findsOneWidget);
    expect(find.text('Versione live, 7 s più lungo'), findsOneWidget);
    expect(find.text('Nessun risultato'), findsOneWidget);
    expect(find.bySemanticsLabel('Scarica Song 1, 3:21'), findsOneWidget);
    expect(find.bySemanticsLabel('Salta Song 2'), findsOneWidget);
    expect(find.text('Riprova tutti'), findsOneWidget);

    await tester.tap(find.text('Salta').last);
    await tester.pump(const Duration(milliseconds: 300));
    final left = await tester.runAsync(
        () => ImportRepository(h.db).item(iid, 2));
    expect(left!.state, ImportItemStatus.skipped);
    await h.dispose(tester);
  });

  testWidgets('any failure of the manual search stops the spinner and says so (F-1893)', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester);
    final (_, iid) = await seed(tester, h);
    await h.pump(tester, ImportReviewScreen(importId: iid),
        textScale: 2, extraOverrides: [youtubeServiceProvider.overrideWithValue(_BrokenYoutube())]);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final manual = find.bySemanticsLabel('Cerca a mano Song 2');
    await tester.scrollUntilVisible(manual, 300, scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(manual);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(manual);
    await tester.pumpAndSettle();
    await tester.showKeyboard(find.byType(TextField));
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pump();
    await tester.pump();
    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(find.text('Ricerca non riuscita: riprova.'), findsOneWidget);
    await h.dispose(tester);
  });

  test('progress counts planned rows apart and ignores removed ones', () {
    final imp = PlaylistImport(
        id: 1,
        playlistId: 1,
        sourceName: 'Mood',
        createdAt: 0,
        status: 1,
        sourceKind: 'exportify',
        numberFiles: false,
        linkOnly: false,
        planFirst: true,
        fetchCovers: false);
    PlaylistImportItem item(int i, ImportItemStatus s) => PlaylistImportItem(
        importId: 1, rowIndex: i, title: 't$i', artists: 'a', status: s.index);
    final p = ImportProgress.from(imp, [
      item(0, ImportItemStatus.downloaded),
      item(1, ImportItemStatus.linked),
      item(2, ImportItemStatus.planned),
      item(3, ImportItemStatus.planned),
      item(4, ImportItemStatus.removed),
      item(5, ImportItemStatus.pending),
    ]);
    expect(p.planned, 2);
    expect(p.total, 5, reason: 'the removed row is not part of the import');
    expect(p.done, 4);
  });

  testWidgets('a downloaded file of the wrong length can be kept', (tester) async {
    tester.view.physicalSize = const Size(600, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester, tracks: 1);
    final (_, iid) = await seed(tester, h);
    await tester.runAsync(() async {
      final t = await h.db.select(h.db.tracks).getSingle();
      await h.db.update(h.db.tracks).write(
          const TracksCompanion(durationMs: Value(238000)));
      await ImportRepository(h.db).setItem(iid, 3,
          status: ImportItemStatus.review, trackId: Value(t.id));
    });
    await h.pump(tester, ImportReviewScreen(importId: iid));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Durata diversa: 3:58 invece di 3:20'), findsOneWidget);
    await tester.tap(find.text('Tieni questo'));
    await tester.pump(const Duration(milliseconds: 300));
    final kept = await tester.runAsync(() => ImportRepository(h.db).item(iid, 3));
    expect(kept!.state, ImportItemStatus.downloaded);
    await h.dispose(tester);
  });

  testWidgets('playlist banner shows counters and offers resume and review',
      (tester) async {
    tester.view.physicalSize = const Size(600, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester);
    final (pid, _) = await seed(tester, h);
    await h.pump(tester, Scaffold(body: ImportBanner(playlistId: pid)));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Importazione in pausa: 3 di 4, 1 da verificare, 1 non trovato'),
        findsOneWidget);
    expect(find.text('Riprendi'), findsOneWidget);
    expect(find.text('Sistema 2 brani'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('banner is hidden when nothing needs attention', (tester) async {
    final h = await Harness.create(tester);
    late int pid;
    await tester.runAsync(() async {
      pid = await PlaylistRepository(h.db).create('Plain');
    });
    await h.pump(tester, Scaffold(body: ImportBanner(playlistId: pid)));
    expect(find.byType(Container), findsNothing);
    await h.dispose(tester);
  });
}
