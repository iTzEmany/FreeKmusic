import 'package:codecore/ui/screens/library/album_detail_screen.dart';
import 'package:codecore/data/repositories/library_queries.dart';
import 'dart:io';

import 'package:codecore/ui/widgets/cover_image.dart';
import 'package:drift/drift.dart' show Value;
import 'package:codecore/data/db/app_database.dart' show Track, TracksCompanion;
import 'package:codecore/providers/keep_offline_providers.dart';
import 'package:codecore/providers/ytm_catalog_providers.dart' show albumMissingTracksProvider;
import 'package:codecore/core/online/yt_types.dart' show YtResult;
import 'package:codecore/ui/screens/online/online_song_row.dart';
import 'package:codecore/ui/widgets/net_thumbnail.dart';
import 'package:codecore/core/online/ytm_artist.dart' show YtmAlbumTrack;
import 'package:codecore/ui/widgets/track_row.dart' show LiveTrackRow;
import 'package:codecore/ui/widgets/track_table.dart';
import 'package:codecore/providers/settings_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/temp_dir.dart';
import 'package:codecore/data/repositories/cover_rows_repository.dart';

void main() {
  testWidgets('a missing song with no number is still an album row: 40 dp cover, no artist and album columns', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester, tracks: 4);
    await h.pump(
      tester,
      const AlbumDetailScreen(
        album: AlbumSummary(
          albumKey: 'artist|album 0',
          title: 'Album 0',
          artist: 'Artist',
          variousArtists: false,
          trackCount: 2,
          durationMs: 370000,
          year: 2019,
          coverKey: null,
        ),
      ),
      extraOverrides: [
        albumMissingTracksProvider.overrideWith((ref, key) async => const [
              YtmAlbumTrack(null, YtResult(id: 'm', title: 'Lost one', channel: 'Other', duration: null, album: 'Elsewhere')),
            ]),
      ],
    );
    await tester.runAsync(() => pumpEventQueue(times: 100));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Altri brani dell’album'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    final row = find.byType(OnlineSongRow);
    expect(tester.getSize(find.descendant(of: row, matching: find.byType(NetThumbnail))), const Size.square(40));
    expect(find.text('Elsewhere'), findsNothing);
    await h.dispose(tester);
  });

  testWidgets('wide window: the album is a table and a click plays the list as shown (156.6)', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester, tracks: 4);
    await h.pump(
      tester,
      const AlbumDetailScreen(
        album: AlbumSummary(
          albumKey: 'artist|album 0',
          title: 'Album 0',
          artist: 'Artist',
          variousArtists: false,
          trackCount: 2,
          durationMs: 370000,
          year: 2019,
          coverKey: null,
        ),
      ),
    );
    await tester.runAsync(() => pumpEventQueue(times: 100));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(TrackTable), findsOneWidget);
    expect(find.text('Durata'), findsOneWidget);
    await tester.tap(find.byType(LiveTrackRow).last);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    final shown = await tester.runAsync(
      () => h.db.select(h.db.tracks).get().then((r) => r.where((t) => t.albumKey == 'artist|album 0').map((t) => t.id).toList()..sort()),
    );
    expect(h.handler.queueIds.toList()..sort(), shown, reason: 'the queue is the album list');
    expect(h.handler.currentIndex, 1);
    await h.dispose(tester);
  });

  testWidgets('album rows show the duration on a 360 px phone', (tester) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester, tracks: 4);
    await h.pump(
      tester,
      const AlbumDetailScreen(
        album: AlbumSummary(
          albumKey: 'artist|album 0',
          title: 'Album 0',
          artist: 'Artist',
          variousArtists: false,
          trackCount: 2,
          durationMs: 370000,
          year: 2019,
          coverKey: null,
        ),
      ),
    );
    await tester.runAsync(
        () => pumpEventQueue(times: 100));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    // Two tracks of 3:05 in album 0.
    expect(find.text('3:05'), findsNWidgets(2));
    expect(tester.takeException(), isNull);
    await h.dispose(tester);
  });

  testWidgets('the album menu has «Cambia copertina»; «Ripristina» appears once a track has a hand-picked album cover',
      (tester) async {
    final h = await Harness.create(tester, tracks: 4);
    await h.pump(
      tester,
      const AlbumDetailScreen(
        album: AlbumSummary(
          albumKey: 'artist|album 0',
          title: 'Album 0',
          artist: 'Artist',
          variousArtists: false,
          trackCount: 2,
          durationMs: 370000,
          year: 2019,
          coverKey: null,
        ),
      ),
    );
    Future<void> settle() async {
      await tester.runAsync(() => pumpEventQueue(times: 100));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 300));
    }

    await settle();
    await tester.tap(find.byTooltip('Altre azioni').first);
    await tester.pumpAndSettle();
    expect(find.text('Cambia copertina'), findsOneWidget);
    expect(find.text('Ripristina copertina originale'), findsNothing);
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();

    await tester.runAsync(() => CoverRowsRepository(h.db).setManualAlbumCover('artist|album 0', 'manual-key'));
    await settle();
    await tester.tap(find.byTooltip('Altre azioni').first);
    await tester.pumpAndSettle();
    expect(find.text('Ripristina copertina originale'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('picking a library cover gives the album a new cover key on screen, cover_source 1', (tester) async {
    final dir = tempDir('album_cover');
    await tester.runAsync(() => File('${dir.path}/libkey.jpg').writeAsBytes([1, 2, 3]));
    final h = await Harness.create(tester, tracks: 4);
    h.coversDir = dir;
    // Album 1 has a cover; album 0 (the one on screen) has none.
    await tester.runAsync(() => (h.db.update(h.db.tracks)..where((t) => t.albumKey.equals('artist|album 1')))
        .write(const TracksCompanion(coverKey: Value('libkey'))));
    await h.pump(
      tester,
      const AlbumDetailScreen(
        album: AlbumSummary(
          albumKey: 'artist|album 0',
          title: 'Album 0',
          artist: 'Artist',
          variousArtists: false,
          trackCount: 2,
          durationMs: 370000,
          year: 2019,
          coverKey: null,
        ),
      ),
    );
    Future<void> settle() async {
      for (var i = 0; i < 3; i++) {
        await tester.runAsync(() => pumpEventQueue(times: 100));
        await tester.pump(const Duration(milliseconds: 300));
      }
    }

    await settle();
    await tester.tap(find.byTooltip('Altre azioni').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cambia copertina'));
    await settle();
    await tester.tap(find.byKey(const ValueKey('library-cover-libkey')));
    // Several rounds: each file and DB step needs the real loop, then a pump.
    Future<List<Track>> rawAlbum0() async => (await h.db.select(h.db.tracks).get()).where((t) => t.albumKey == 'artist|album 0').toList();
    // The steps continue in the fake zone: poll the db in real time and pump between checks.
    var applied = false;
    final end = DateTime.now().add(const Duration(seconds: 20));
    while (!applied) {
      applied = (await tester.runAsync(() async => (await rawAlbum0()).every((t) => t.coverSource == 1)))!;
      if (applied) break;
      if (DateTime.now().isAfter(end)) fail('the library cover was never applied to the album');
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
      await tester.pump(const Duration(milliseconds: 300));
    }
    await settle();
    final rows = (await tester.runAsync(rawAlbum0))!;
    expect(rows.map((t) => t.coverSource), everyElement(1));
    final newKey = rows.first.coverKey;
    expect(newKey, isNot(anyOf(isNull, 'libkey')));
    final covers = tester.widgetList<CoverImage>(find.byType(CoverImage)).toList()
      ..sort((a, b) => b.size.compareTo(a.size));
    expect(covers.first.coverKey, newKey, reason: 'the header follows the new key');
    await h.dispose(tester);
  });

  testWidgets('album «Scarica» icon hands the album tracks to keepOffline and says how many go', (tester) async {
    final h = await Harness.create(tester, tracks: 4);
    await tester.runAsync(() => h.db.update(h.db.tracks).write(const TracksCompanion(kind: Value(2), saved: Value(true))));
    final got = <int>[];
    const queued = 2;
    await h.pump(
      tester,
      const AlbumDetailScreen(
        album: AlbumSummary(
          albumKey: 'artist|album 0',
          title: 'Album 0',
          artist: 'Artist',
          variousArtists: false,
          trackCount: 2,
          durationMs: 370000,
          year: 2019,
          coverKey: null,
        ),
      ),
      extraOverrides: [
        keepOfflineProvider.overrideWithValue((tracks) async {
          got.addAll([for (final t in tracks) t.id]);
          return queued;
        }),
      ],
    );
    Future<void> settle() async {
      await tester.runAsync(() => pumpEventQueue(times: 100));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 300));
    }

    await settle();
    await tester.tap(find.byTooltip('Offline'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Per sempre'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(got, hasLength(2));
    expect(find.text('2 brani in download'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('the Offline mark of an album is the canonical key, whichever entry of the grid it is marked from (B5)', (tester) async {
    final h = await Harness.create(tester, tracks: 0);
    await tester.runAsync(() => h.db.into(h.db.tracks).insert(TracksCompanion.insert(
        path: 'stream:youtube:s', title: 'Streamed song', albumKey: 'stream|art|alb', format: '', sizeBytes: 0, mtimeMs: 0, addedAt: 1,
        kind: const Value(2), saved: const Value(true))));
    await h.pump(
      tester,
      const AlbumDetailScreen(
        album: AlbumSummary(
            albumKey: 'stream|art|alb', title: 'Alb', artist: 'Art', variousArtists: false, trackCount: 1, durationMs: 1, year: null, coverKey: null),
      ),
    );
    await tester.runAsync(() => pumpEventQueue(times: 100));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    final c = ProviderScope.containerOf(tester.element(find.byType(Scaffold).first));
    c.read(settingsProvider.notifier).update((s) => s.copyWith(offlineAuto: true));
    await tester.tap(find.byTooltip('Offline'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gestiti da soli'));
    await tester.pumpAndSettle();
    expect(c.read(settingsProvider).offlinePlaylists, ['a:art|alb']);
    await h.dispose(tester);
  });

  testWidgets('an album page opened on a stream key follows the album when a download rewrites it', (tester) async {
    final h = await Harness.create(tester, tracks: 0);
    final id = (await tester.runAsync(() => h.db.into(h.db.tracks).insert(TracksCompanion.insert(
        path: 'stream:youtube:s', title: 'Streamed song', albumKey: 'stream|art|alb', format: '', sizeBytes: 0, mtimeMs: 0, addedAt: 1,
        kind: const Value(2), saved: const Value(true)))))!;
    await h.pump(
      tester,
      const AlbumDetailScreen(
        album: AlbumSummary(
            albumKey: 'stream|art|alb', title: 'Alb', artist: 'Art', variousArtists: false, trackCount: 1, durationMs: 1, year: null, coverKey: null),
      ),
    );
    Future<void> settle() async {
      await tester.runAsync(() => pumpEventQueue(times: 100));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 300));
    }

    await settle();
    expect(find.text('Streamed song'), findsOneWidget);
    expect(find.byTooltip('Offline'), findsOneWidget);
    await tester.runAsync(() => (h.db.update(h.db.tracks)..where((t) => t.id.equals(id)))
        .write(const TracksCompanion(albumKey: Value('art|alb'), kind: Value(0), saved: Value(false))));
    await settle();
    expect(find.text('Streamed song'), findsOneWidget, reason: 'the page follows the album to its file key');
    expect(find.byTooltip('Offline'), findsNothing, reason: 'files only: nothing left to download');
    await h.dispose(tester);
  });

  // D-706: no network on its own outside the streaming mode.
  for (final stream in [false, true]) {
    testWidgets('missing album songs: ${stream ? 'streaming loads them by itself' : 'device mode asks with a row first'}',
        (tester) async {
      // Tall: the rows sit under the 200 dp cover header.
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final h = await Harness.create(tester, tracks: 4, streamDefault: stream);
      var asked = 0;
      await h.pump(
        tester,
        const AlbumDetailScreen(
          album: AlbumSummary(
              albumKey: 'artist|album 0', title: 'Album 0', artist: 'Artist', variousArtists: false, trackCount: 2, durationMs: 370000, year: null, coverKey: null),
        ),
        extraOverrides: [
          albumMissingTracksProvider.overrideWith((ref, _) async {
            asked++;
            return [
              const YtmAlbumTrack(
                  9, YtResult(id: 'm1', title: 'Missing One', channel: 'Artist', duration: Duration(minutes: 3))),
            ];
          }),
        ],
      );
      await tester.runAsync(() => pumpEventQueue(times: 100));
      await tester.pump(const Duration(milliseconds: 300));
      if (stream) {
        expect(find.text('Missing One'), findsOneWidget);
      } else {
        expect(asked, 0);
        expect(find.text('Missing One'), findsNothing);
        await tester.scrollUntilVisible(find.text("Altri brani dell’album"), 200, scrollable: find.byType(Scrollable).first);
        await tester.tap(find.text("Altri brani dell’album"));
        await tester.runAsync(() => pumpEventQueue(times: 100));
        await tester.pump(const Duration(milliseconds: 300));
        await tester.scrollUntilVisible(find.text('Missing One'), 200, scrollable: find.byType(Scrollable).first);
        expect(find.text('Missing One'), findsOneWidget);
      }
      expect(asked, 1);
      await h.dispose(tester);
    });
  }
}
