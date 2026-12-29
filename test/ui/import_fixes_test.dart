// Regression tests of the review of phase 278, import half.
import 'dart:async';

import 'package:codecore/core/import_row.dart';
import 'package:codecore/core/online/yt_types.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/import_repository.dart';
import 'package:codecore/data/repositories/playlist_repository.dart';
import 'package:codecore/data/repositories/track_repository.dart';
import 'package:codecore/data/repositories/track_write_repository.dart';
import 'package:codecore/data/settings/key_value_store.dart';
import 'package:codecore/l10n/app_localizations.dart';
import 'package:codecore/providers/import_providers.dart';
import 'package:codecore/providers/youtube_providers.dart';
import 'package:codecore/services/import/import_candidate.dart';
import 'package:codecore/services/import/import_chain.dart';
import 'package:codecore/services/import/import_flags_store.dart';
import 'package:codecore/services/import/playlist_import_service.dart';
import 'package:codecore/services/online/ytdlp/download_index.dart';
import 'package:codecore/services/online/ytdlp/download_queue.dart';
import 'package:codecore/ui/screens/import/import_banner.dart';
import 'package:codecore/ui/screens/import/import_detail_screen.dart';
import 'package:codecore/ui/screens/import/import_match.dart';
import 'package:codecore/ui/screens/import/import_plan_screen.dart';
import 'package:codecore/ui/screens/import/import_review_screen.dart';
import 'package:codecore/ui/widgets/import_event_listener.dart';
import 'package:drift/drift.dart' show Value;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/fake_youtube.dart';
import '../support/wait_until.dart';

const _two = '[{"id":"a","title":"Song","channel":"Band","durationSec":200,"score":0.6}]';

/// Records the calls; the chain is read from the database like the real one.
class _Fake implements PlaylistImportService {
  _Fake(this.repo);

  final ImportRepository repo;
  final calls = <String>[];
  final events_ = StreamController<ImportEvent>.broadcast();
  Completer<void>? gate;
  bool fail = false;

  @override
  Stream<ImportEvent> get events => events_.stream;

  @override
  Future<void> recoverAfterRestart() async {}

  @override
  Future<List<PlaylistImport>> chainOf(int importId) async {
    final imp = (await repo.get(importId))!;
    return groupImportChains(await repo.forPlaylist(imp.playlistId))
        .firstWhere((c) => c.any((i) => i.id == importId));
  }

  @override
  Future<void> retry(int importId) async {
    calls.add('retry $importId');
    if (fail) throw StateError('db busy');
    await gate?.future;
  }

  @override
  Future<void> download(int importId, int rowIndex, YtResult result) async {
    calls.add('download $rowIndex');
    if (fail) throw StateError('no disk');
    await gate?.future;
  }

  @override
  Duration? etaFor(int importId, int rowsLeft) => null;

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

void _phone(WidgetTester tester) {
  tester.view.physicalSize = const Size(360, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

/// Two blocks of one import: the first finished with a failed and a not found
/// row, the second with a not found and a pending one.
Future<(int, int)> _chain(WidgetTester tester, Harness h, ImportStatus second) async {
  final repo = ImportRepository(h.db);
  late int a, b;
  await tester.runAsync(() async {
    final pid = await PlaylistRepository(h.db).create('Mood');
    a = await repo.create(playlistId: pid, sourceName: 'Mood (1/2)', rows: const [
      ImportRow(index: 0, title: 'Uno', artists: ['Band']),
      ImportRow(index: 1, title: 'Due', artists: ['Band']),
    ]);
    b = await repo.create(playlistId: pid, sourceName: 'Mood (2/2)', rows: const [
      ImportRow(index: 2, title: 'Tre', artists: ['Band']),
      ImportRow(index: 3, title: 'Quattro', artists: ['Band']),
    ]);
    await repo.setItem(a, 0, status: ImportItemStatus.failed);
    await repo.setItem(a, 1, status: ImportItemStatus.notFound);
    await repo.setItem(b, 2, status: ImportItemStatus.notFound);
    await repo.setStatus(a, ImportStatus.finished);
    await repo.setStatus(b, second);
  });
  return (a, b);
}

Future<_Fake> _review(WidgetTester tester, Harness h, int id, {_Fake? svc}) async {
  final fake = svc ?? _Fake(ImportRepository(h.db));
  await h.pump(tester, ImportReviewScreen(importId: id),
      extraOverrides: [playlistImportServiceProvider.overrideWithValue(fake)]);
  await pumpUntil(tester, () => find.text('Riprova tutti').evaluate().isNotEmpty);
  return fake;
}

void main() {
  testWidgets('retry all leaves a cancelled block alone and lists failed rows with an error', (tester) async {
    tester.view.physicalSize = const Size(360, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester);
    final (a, _) = await _chain(tester, h, ImportStatus.cancelled);
    final svc = await _review(tester, h, a);
    await pumpUntil(tester, () => find.textContaining('3 brani').evaluate().isNotEmpty);
    expect(find.text('Uno'), findsOneWidget);
    expect(find.text('Non riuscito: riprova o cerca a mano'), findsOneWidget);
    expect(find.text('Nessun risultato'), findsNWidgets(2), reason: 'only the two not found');
    await tester.tap(find.text('Riprova tutti'));
    await pumpUntil(tester, () => svc.calls.isNotEmpty);
    await tester.pump();
    expect(svc.calls, ['retry $a']);
    await h.dispose(tester);
  });

  testWidgets('retry all covers every live block and a double tap retries once', (tester) async {
    _phone(tester);
    final h = await Harness.create(tester);
    final (a, b) = await _chain(tester, h, ImportStatus.running);
    final svc = _Fake(ImportRepository(h.db))..gate = Completer<void>();
    await _review(tester, h, a, svc: svc);
    await pumpUntil(tester, () => find.textContaining('3 brani').evaluate().isNotEmpty);
    await tester.tap(find.text('Riprova tutti'));
    await tester.tap(find.text('Riprova tutti'));
    await pumpUntil(tester, () => svc.calls.isNotEmpty);
    svc.gate!.complete();
    await pumpUntil(tester, () => svc.calls.length >= 2);
    await tester.pump();
    expect(svc.calls, ['retry $a', 'retry $b']);
    await h.dispose(tester);
  });

  testWidgets('a retry that throws is said', (tester) async {
    _phone(tester);
    final h = await Harness.create(tester);
    final (a, _) = await _chain(tester, h, ImportStatus.cancelled);
    final svc = _Fake(ImportRepository(h.db))..fail = true;
    await _review(tester, h, a, svc: svc);
    await tester.tap(find.text('Riprova tutti'));
    await pumpUntil(tester, () => find.text('Non riesco ad avviare il download: riprova.').evaluate().isNotEmpty);
    expect(tester.takeException(), isNull);
    await h.dispose(tester);
  });

  testWidgets('a candidate tapped twice is downloaded once; a failed one can be tapped again', (tester) async {
    _phone(tester);
    final h = await Harness.create(tester);
    final repo = ImportRepository(h.db);
    late int iid;
    await tester.runAsync(() async {
      final pid = await PlaylistRepository(h.db).create('Mood');
      iid = await repo.create(playlistId: pid, sourceName: 'Mood', rows: const [
        ImportRow(index: 0, title: 'Song', artists: ['Band']),
      ]);
      await repo.setItem(iid, 0, status: ImportItemStatus.review, candidates: const Value(_two));
      await repo.setStatus(iid, ImportStatus.paused);
    });
    final svc = _Fake(repo)..fail = true;
    await h.pump(tester, ImportReviewScreen(importId: iid),
        extraOverrides: [playlistImportServiceProvider.overrideWithValue(svc)]);
    await pumpUntil(tester, () => find.text('Scarica').evaluate().isNotEmpty);
    await tester.tap(find.text('Scarica'));
    await tester.pump();
    svc
      ..fail = false
      ..gate = Completer<void>();
    await tester.tap(find.text('Scarica'));
    await tester.tap(find.text('Scarica'));
    expect(svc.calls, ['download 0', 'download 0']);
    await h.dispose(tester);
  });

  testWidgets('a manual download that fails is said after the sheet closed', (tester) async {
    _phone(tester);
    final h = await Harness.create(tester);
    final (a, _) = await _chain(tester, h, ImportStatus.cancelled);
    final svc = _Fake(ImportRepository(h.db))..fail = true;
    await h.pump(tester, ImportReviewScreen(importId: a), extraOverrides: [
      playlistImportServiceProvider.overrideWithValue(svc),
      youtubeServiceProvider.overrideWithValue(_Found()),
    ]);
    await pumpUntil(tester, () => find.bySemanticsLabel('Cerca a mano Uno').evaluate().isNotEmpty);
    await tester.tap(find.bySemanticsLabel('Cerca a mano Uno'));
    await tester.pumpAndSettle();
    await tester.showKeyboard(find.byType(TextField));
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Found one'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Non riesco ad avviare il download: riprova.'), findsOneWidget);
    await h.dispose(tester);
  });

  // Where the detail page is when the import ends, and whether the notice shows.
  for (final (name, shown) in const [
    ('none', true),
    ('current', false),
    ('covered', true),
    ('under the root', true),
    ('hidden tab', true),
    ('closed', true),
  ]) {
    testWidgets('completion notice with the detail page: $name', (tester) async {
      _phone(tester);
      final h = await Harness.create(tester);
      final (a, _) = await _chain(tester, h, ImportStatus.finished);
      final svc = _Fake(ImportRepository(h.db));
      final nested = GlobalKey<NavigatorState>();
      await h.pump(
        tester,
        Builder(
          builder: (context) => Scaffold(
            body: Column(
              children: [
                const ImportEventListener(),
                Expanded(
                  child: TickerMode(
                    enabled: name != 'hidden tab',
                    child: Navigator(
                      key: nested,
                      onGenerateRoute: (_) => MaterialPageRoute<void>(builder: (_) => const SizedBox()),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        extraOverrides: [playlistImportServiceProvider.overrideWithValue(svc)],
      );
      if (name != 'none') {
        nested.currentState!.push(MaterialPageRoute<void>(builder: (_) => ImportDetailScreen(importId: a)));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
      }
      Widget other(BuildContext _) => const Scaffold(body: Text('other'));
      if (name == 'covered') nested.currentState!.push(MaterialPageRoute<void>(builder: other));
      if (name == 'under the root') {
        Navigator.of(nested.currentContext!, rootNavigator: true)
            .push(PageRouteBuilder<void>(opaque: false, pageBuilder: (c, _, _) => other(c)));
      }
      if (name == 'closed') nested.currentState!.pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      svc.events_.add(ImportEvent(ImportEventKind.completed, a));
      for (var i = 0; i < 20; i++) {
        await tester.runAsync(() => h.db.customSelect('SELECT 1').get());
        await tester.pump();
      }
      expect(find.textContaining('Importazione completata'), shown ? findsWidgets : findsNothing);
      await h.dispose(tester);
    });
  }

  testWidgets('the status is read at rest only, and removed rows are not shown', (tester) async {
    _phone(tester);
    final h = await Harness.create(tester);
    final repo = ImportRepository(h.db);
    late int iid;
    await tester.runAsync(() async {
      final pid = await PlaylistRepository(h.db).create('Mood');
      iid = await repo.create(playlistId: pid, sourceName: 'Mood', rows: const [
        ImportRow(index: 0, title: 'Uno', artists: ['Band']),
        ImportRow(index: 1, title: 'Due', artists: ['Band']),
        ImportRow(index: 2, title: 'Via', artists: ['Band']),
      ]);
      await repo.setItem(iid, 0, status: ImportItemStatus.downloaded);
      await repo.setItem(iid, 2, status: ImportItemStatus.removed);
      await repo.setStatus(iid, ImportStatus.running);
    });
    // Between two songs of a streaming import: nothing searched, nothing downloaded.
    await h.pump(tester, ImportDetailScreen(importId: iid), extraOverrides: [
      importStepsProvider.overrideWith((ref) => Stream.value(const {})),
      playlistImportServiceProvider.overrideWithValue(_Fake(repo)),
      importWaitProvider.overrideWith((ref) => Stream.value(null)),
    ]);
    bool live(String text) => tester.getSemantics(find.text(text)).flagsCollection.isLiveRegion;
    await pumpUntil(tester, () => find.text('1 brano su 2 pronto').evaluate().isNotEmpty);
    expect(find.text('Via'), findsNothing);
    expect(live('1 brano su 2 pronto'), isFalse);
    await tester.runAsync(() => repo.setItem(iid, 1, status: ImportItemStatus.downloaded));
    await pumpUntil(tester, () => find.text('2 brani su 2 pronti').evaluate().isNotEmpty);
    expect(live('2 brani su 2 pronti'), isTrue);
    await h.dispose(tester);
  });

  testWidgets('the playlist banner at 200 % keeps its text and both buttons', (tester) async {
    _phone(tester);
    final h = await Harness.create(tester);
    final (a, _) = await _chain(tester, h, ImportStatus.paused);
    late int pid;
    await tester.runAsync(() async => pid = (await ImportRepository(h.db).get(a))!.playlistId);
    await h.pump(tester, Scaffold(body: ImportBanner(playlistId: pid)),
        textScale: 2, extraOverrides: [playlistImportServiceProvider.overrideWithValue(_Fake(ImportRepository(h.db)))]);
    await pumpUntil(tester, () => find.text('Riprendi').evaluate().isNotEmpty);
    expect(tester.takeException(), isNull);
    expect(find.text('Sistema 3 brani').hitTestable(), findsOneWidget);
    expect(find.text('Riprendi').hitTestable(), findsOneWidget);
    await h.dispose(tester);
  });

  test('a match is claimed only when something was compared', () {
    final l = lookupAppLocalizations(const Locale('it'));
    PlaylistImportItem want(String title, int? ms) => PlaylistImportItem(
        importId: 1, rowIndex: 0, title: title, artists: 'Oasis', durationMs: ms, status: 0);
    MatchDiff diff(String title, int? ms, String found, int? secs) =>
        matchDiff(l, want(title, ms), ImportCandidate(id: 'a', title: found, channel: 'c', durationSec: secs));

    for (final (ms, secs) in const [(null, 200), (200000, null), (0, 200), (200000, 0)]) {
      final unrelated = diff('Yesterday', ms, '10 hours of rain sounds', secs);
      expect((unrelated.off, unrelated.same, unrelated.text), (true, false, 'Titolo diverso'), reason: '$ms $secs');
      final related = diff('Yesterday', ms, 'Yesterday (Official)', secs);
      expect((related.off, related.same), (false, false), reason: '$ms $secs');
    }
    expect(diff('Song', 200000, 'Song', 205).same, isTrue);
    expect(diff('Song', 200000, 'Song', 195).same, isTrue);
    expect(diff('Song', 200000, 'Song', 206).text, '6 s più lungo');
    expect(diff('Song', 200000, 'Song', 194).text, '6 s più corto');
    expect(diff('Lightning Crashes', 200000, 'Live - Lightning Crashes (Acoustic)', 200).text, 'Versione acoustic');
    expect(diff('Live and Let Die', 200000, 'Live and Let Die (Remix)', 200).text, 'Versione remix');
    expect(diff('Song - Live', 200000, 'Song', 200).text, 'Versione diversa');
    expect(diff('Live Forever', 200000, 'Oasis - Live Forever (Official Video)', 200).off, isFalse);
  });

  testWidgets('the playlist keeps the CSV order and unticked rows are not downloaded (D-1470)', (tester) async {
    _phone(tester);
    final h = await Harness.create(tester);
    final repo = ImportRepository(h.db);
    final playlists = PlaylistRepository(h.db);
    final tracks = TrackRepository(h.db);
    final queued = <(YtResult, String)>[];
    final settled = StreamController<DownloadItem>.broadcast();
    final svc = PlaylistImportService(
      flags: ImportFlagsStore(SharedPreferencesStore.open),
      imports: repo,
      playlists: playlists,
      loadLibrary: tracks.liteEntries,
      youtube: FakeYoutube(),
      enqueue: (r, tag) => queued.add((r, tag)),
      cancelDownloads: (_) {},
      settled: settled.stream,
      trackIdForPath: tracks.idForPath,
      pathForVideo: (_) async => null,
      applyTags: (_, _) async {},
      searchGap: Duration.zero,
      pollDelay: Duration.zero,
    );
    late int pid, iid;
    await tester.runAsync(() async {
      pid = await playlists.create('Mood');
      iid = await repo.create(playlistId: pid, sourceName: 'Mood', planFirst: true, rows: [
        for (var n = 0; n < 4; n++)
          ImportRow(index: n, title: 'Song $n', artists: const ['Band'], durationMs: n == 2 ? 120000 : 200000),
      ]);
      for (var n = 0; n < 4; n++) {
        await repo.setItem(iid, n,
            status: ImportItemStatus.planned,
            videoId: Value('v$n'),
            candidates: Value('[{"id":"v$n","title":"Song $n","channel":"Band","durationSec":200,"score":0.95}]'),
            score: const Value(0.95));
      }
      await repo.setStatus(iid, ImportStatus.paused);
    });
    await h.pump(tester, ImportPlanScreen(importId: iid, reviewPage: (_) => const SizedBox()), extraOverrides: [
      playlistImportServiceProvider.overrideWithValue(svc),
      downloadIndexProvider.overrideWith((ref) async => DownloadIndex(DownloadIndex.defaultFile(h.coversDir.path))),
    ]);
    await pumpUntil(tester, () => find.text('Scarica 4 brani').evaluate().isNotEmpty);
    expect(tester.getTopLeft(find.byKey(const ValueKey('plan-check-2'))).dy,
        lessThan(tester.getTopLeft(find.byKey(const ValueKey('plan-check-0'))).dy),
        reason: 'the doubtful one is on top on screen');
    await tester.tap(find.byKey(const ValueKey('plan-check-0')));
    await tester.pump();
    await tester.tap(find.text('Scarica 3 brani'));
    await pumpUntil(tester, () => queued.length == 3);
    expect([for (final q in queued) q.$1.id]..sort(), ['v1', 'v2', 'v3']);
    // The downloads end in the order of the screen: doubtful first.
    for (final id in ['v2', 'v1', 'v3']) {
      final (r, tag) = queued.firstWhere((q) => q.$1.id == id);
      await tester.runAsync(() async {
        await TrackWriteRepository(h.db).upsertBatch([
          TracksCompanion.insert(
              path: '/m/$id.mp3',
              title: id,
              albumKey: 'k',
              format: 'mp3',
              sizeBytes: 1,
              mtimeMs: 1,
              addedAt: 1,
              durationMs: const Value(200000)),
        ]);
      });
      settled.add(DownloadItem(id: 1, result: r, status: DownloadStatus.done, tag: tag, path: '/m/$id.mp3'));
      var done = false;
      final row = parseImportTag(tag)!.$2;
      for (var i = 0; i < 200 && !done; i++) {
        await tester.runAsync(() async => done = (await repo.item(iid, row))!.state == ImportItemStatus.downloaded);
        await tester.pump();
      }
      expect(done, isTrue, reason: id);
    }
    late List<String> order;
    await tester.runAsync(() async => order = [for (final t in await playlists.watchTracks(pid).first) t.title]);
    expect(order, ['v1', 'v2', 'v3']);
    svc.dispose();
    await h.dispose(tester);
  });
}

class _Found extends FakeYoutube {
  @override
  Future<List<YtResult>> search(String query) async =>
      [const YtResult(id: 'f', title: 'Found one', channel: 'c', duration: Duration(seconds: 100))];
}
