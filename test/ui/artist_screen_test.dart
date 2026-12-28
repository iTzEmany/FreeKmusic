import 'dart:async';

import 'package:codecore/core/constants.dart';
import 'package:codecore/core/online/ytm_artist.dart';
import 'package:codecore/data/repositories/follow_repository.dart';
import 'package:codecore/data/repositories/library_queries.dart';
import 'package:codecore/ui/screens/library/album_detail_screen.dart';
import 'package:drift/drift.dart' show Value;
import 'package:dio/dio.dart' show CancelToken;
import 'package:codecore/providers/ytm_catalog_providers.dart';
import 'package:codecore/providers/cover_ops.dart';
import 'package:codecore/providers/credits_providers.dart';
import 'package:codecore/providers/library_providers.dart';
import 'package:codecore/ui/screens/library/artist_screen.dart';
import 'package:codecore/ui/screens/online/artist_page_screen.dart';
import 'package:codecore/ui/widgets/album_card.dart';
import 'package:codecore/ui/widgets/play_buttons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/fake_ytm.dart';
import '../support/releases_support.dart';
import '../support/row_playback.dart';
import '../support/wait_until.dart';

List<AlbumSummary> _albums(int n) => [
  for (var i = 0; i < n; i++)
    AlbumSummary(
      albumKey: 'a|$i',
      title: 'Album $i',
      artist: 'A',
      variousArtists: false,
      trackCount: 5,
      durationMs: 1000,
      year: 2000 + i,
      coverKey: null,
    ),
];

class _Found extends FakeCatalog {
  _Found() : super((q) async => null);
  @override
  Future<List<YtmArtistRef>> searchArtists(String query, String hl, {CancelToken? cancel}) async =>
      const [YtmArtistRef(id: 'UCa', name: 'Artist')];
}

void main() {
  for (final n in [1, 5]) {
    testWidgets('$n albums -> a grid of covers; a tap opens the album', (tester) async {
      phoneView(tester, const Size(360, 2400));
      final h = await Harness.create(tester);
      await h.pump(
        tester,
        const ArtistDetailScreen(artist: ArtistSummary(key: 'a', name: 'A', trackCount: 0, albumCount: 0)),
        extraOverrides: [
          artistAlbumsProvider('a').overrideWith((ref) => Stream.value(_albums(n))),
          artistTracksProvider('a').overrideWith((ref) => Stream.value([])),
        ],
      );
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(AlbumCard), findsNWidgets(n));
      expect(find.text('2000, 5 brani'), findsOneWidget);
      await tester.tap(find.text('Album 0'));
      await settle(tester);
      expect(find.byType(AlbumDetailScreen), findsOneWidget);
      await h.dispose(tester);
    });
  }

  Future<Harness> openArtist(WidgetTester tester, {int tracks = 0, Future<void> Function(Harness h)? seed}) async {
    phoneView(tester, const Size(360, 2400));
    final h = await Harness.create(tester, tracks: tracks);
    if (seed != null) await tester.runAsync(() => seed(h));
    await h.pump(
      tester,
      const ArtistDetailScreen(artist: ArtistSummary(key: 'artist', name: 'Artist', trackCount: 4, albumCount: 2)),
    );
    await settle(tester);
    return h;
  }

  testWidgets('not followed: «Segui» as text, no bell; YouTube Music is in the ⋮', (tester) async {
    final h = await openArtist(tester);
    expect(find.widgetWithText(OutlinedButton, 'Segui'), kEnableYoutube ? findsOneWidget : findsNothing);
    expect(find.byIcon(Icons.notifications_none_rounded), findsNothing);
    await tester.tap(find.byKey(const ValueKey('artist-more')));
    await tester.pumpAndSettle();
    expect(find.text('Su YouTube Music'), kEnableYoutube ? findsOneWidget : findsNothing);
    await h.dispose(tester);
  });

  testWidgets('«Su YouTube Music» in the ⋮ opens the artist page', (tester) async {
    if (!kEnableYoutube) return;
    phoneView(tester, const Size(360, 2400));
    final h = await Harness.create(tester);
    await h.pump(
      tester,
      const ArtistDetailScreen(artist: ArtistSummary(key: 'artist', name: 'Artist', trackCount: 0, albumCount: 0)),
      extraOverrides: [
        ytmCatalogProvider.overrideWithValue(_Found()),
        artistPageProvider.overrideWith((ref, id) => Completer<Never>().future),
      ],
    );
    await settle(tester);
    await tester.tap(find.byKey(const ValueKey('artist-more')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Su YouTube Music'));
    await settle(tester);
    await settle(tester);
    expect(find.byType(ArtistPageScreen), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('a followed artist with that name reads «Segui già»', (tester) async {
    if (!kEnableYoutube) return;
    final h = await openArtist(
      tester,
      seed: (h) => FollowRepository(h.db).follow(const YtmArtistRef(id: 'UCa', name: 'ARTIST')),
    );
    expect(find.text('Segui già'), findsOneWidget);
    expect(find.text('Segui'), findsNothing);
    await h.dispose(tester);
  });

  testWidgets('«Segui» looks the artist up and follows the one found', (tester) async {
    if (!kEnableYoutube) return;
    phoneView(tester, const Size(360, 2400));
    final h = await Harness.create(tester);
    final checks = FakeChecks(h.db, h.store);
    await h.pump(
      tester,
      const ArtistDetailScreen(artist: ArtistSummary(key: 'artist', name: 'Artist', trackCount: 0, albumCount: 0)),
      extraOverrides: [checks.override, ytmCatalogProvider.overrideWithValue(_Found())],
    );
    await settle(tester);
    await tester.tap(find.byKey(const ValueKey('follow-button')));
    await settle(tester);
    await settle(tester);
    expect(find.text('Segui già'), findsOneWidget);
    await h.dispose(tester);
    checks.dispose();
  });

  testWidgets('«Più ascoltati»: «Tutti» opens every track of the artist', (tester) async {
    final h = await openArtist(
      tester,
      tracks: 7,
      seed: (h) => h.db.update(h.db.tracks).write(const TracksCompanion(playCount: Value(2))),
    );
    expect(shownSongs(), hasLength(5));
    await tester.tap(find.text('Tutti'));
    await settle(tester);
    expect(find.byType(ArtistTracksScreen), findsOneWidget);
    expect(find.textContaining('7 brani'), findsWidgets);
    await h.dispose(tester);
  });

  testWidgets('«Più ascoltati»: no «Tutti» when every track is already shown', (tester) async {
    final h = await openArtist(
      tester,
      tracks: 4,
      seed: (h) => h.db.update(h.db.tracks).write(const TracksCompanion(playCount: Value(2))),
    );
    expect(find.text('Più ascoltati'), findsOneWidget);
    expect(find.text('Tutti'), findsNothing);
    await h.dispose(tester);
  });

  testWidgets('nothing ever played: «Tutti i brani» shows the first five and «Tutti» (F-1900)', (tester) async {
    final h = await openArtist(tester, tracks: 7);
    expect(find.text('Più ascoltati'), findsNothing);
    expect(find.text('Tutti i brani'), findsOneWidget);
    expect(shownSongs(), hasLength(5));
    await tester.tap(find.text('Tutti'));
    await settle(tester);
    expect(find.byType(ArtistTracksScreen), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('never played: a row plays the whole list from it, not the five shown', (tester) async {
    final h = await openArtist(tester, tracks: 7);
    final shown = shownSongs();
    await tester.runAsync(() async {
      await tester.tap(find.text(shown[1]));
      await waitUntil(() => h.handler.currentIndex == 1 && h.handler.queueIds.length == 7, reason: 'all the songs queued');
    });
    await tester.pump(const Duration(milliseconds: 100));
    await h.dispose(tester);
  });

  testWidgets('header: Play, «Segui» and ⋮ share one centre (desktop density)', (tester) async {
    if (!kEnableYoutube) return;
    final h = await openArtist(tester, tracks: 2);
    final play = tester.getCenter(find.byType(PlayCircleButton)).dy;
    expect(tester.getCenter(find.byKey(const ValueKey('follow-button'))).dy, play);
    expect(tester.getCenter(find.byKey(const ValueKey('artist-more'))).dy, play);
    await h.dispose(tester);
  }, variant: TargetPlatformVariant.only(TargetPlatform.linux));

  for (final has in [true, false]) {
    testWidgets('credited tracks ${has ? 'show' : 'hide'} «Compare come»', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final h = await Harness.create(tester);
      Track t(int id, String title) => Track(hiddenByFolder: false, excludeFromStats: false, saved: false, 
        id: id,
        path: '/$title.mp3',
        title: title,
        albumKey: 'y',
        format: 'mp3',
        sizeBytes: 1,
        mtimeMs: 1,
        addedAt: 1,
        durationMs: 1000,
        playCount: 0,
        missing: false,
        ignored: false,
        isFavorite: false,
        enrichStatus: 0,
        hasCover: false,
        userEdited: false,
        coverSource: 0,
        kind: 0,
      );
      await h.pump(
        tester,
        const ArtistDetailScreen(
          artist: ArtistSummary(
            key: 'a',
            name: 'A',
            trackCount: 0,
            albumCount: 0,
          ),
        ),
        extraOverrides: [
          artistAlbumsProvider('a').overrideWith((ref) => Stream.value([])),
          // The artist's own track 3 is not «Compare come» material.
          artistTracksProvider('a')
              .overrideWith((ref) => Stream.value([if (has) t(3, 'C1')])),
          artistCreditedProvider('A').overrideWith(
            (ref) => Stream.value(has
                ? [
                    (role: 'producer', track: t(1, 'P1')),
                    (role: 'producer', track: t(2, 'P2')),
                    (role: 'composer', track: t(3, 'C1')),
                  ]
                : []),
          ),
        ],
      );
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Compare come'), has ? findsOneWidget : findsNothing);
      expect(find.text('P1'), has ? findsOneWidget : findsNothing);
      // Never played, so it is under «Tutti i brani»: once, not again under «Compare come».
      expect(find.text('C1'), has ? findsOneWidget : findsNothing);
      await h.dispose(tester);
    });
  }

  testWidgets('the artist page offers the image change, and the reset only when one is picked', (tester) async {
    final h = await Harness.create(tester);
    await h.pump(
      tester,
      const ArtistDetailScreen(
        artist: ArtistSummary(key: 'a', name: 'A', trackCount: 0, albumCount: 0),
      ),
      extraOverrides: [
        artistAlbumsProvider('a').overrideWith((ref) => Stream.value([])),
        artistTracksProvider('a').overrideWith((ref) => Stream.value([])),
        artistImagesProvider.overrideWith((ref) => Stream.value({'a': 'k'})),
      ],
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byKey(const ValueKey('artist-more')));
    await tester.pumpAndSettle();
    expect(find.text('Cambia copertina'), findsOneWidget);
    expect(find.text('Ripristina immagine automatica'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('«Più ascoltati»: a row plays the most played from it, in that order', (tester) async {
    phoneView(tester, const Size(360, 2400));
    final h = await Harness.create(tester, tracks: 4);
    await tester.runAsync(() async {
      const plays = {'Song 0': 1, 'Song 1': 3, 'Song 2': 5}; // Song 3 never played
      for (final t in await h.db.select(h.db.tracks).get()) {
        await h.db.update(h.db.tracks).replace(t.copyWith(playCount: plays[t.title] ?? 0));
      }
    });
    await h.pump(
      tester,
      const ArtistDetailScreen(
        artist: ArtistSummary(key: 'artist', name: 'Artist', trackCount: 4, albumCount: 2),
      ),
    );
    await settle(tester);
    expect(find.text('Più ascoltati'), findsOneWidget);
    const top = ['Song 2', 'Song 1', 'Song 0'];
    expect(shownSongs(), top);
    for (final i in [1, 2]) {
      await tapAndExpect(tester, h, top, i);
    }
    await h.dispose(tester);
  });
}
