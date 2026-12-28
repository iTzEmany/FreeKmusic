import 'package:codecore/providers/genre_list_providers.dart';
import 'package:codecore/data/repositories/genre_pick_repository.dart';
import 'package:codecore/core/clock.dart';
import 'package:codecore/data/repositories/play_history_repository.dart';
import 'package:codecore/ui/screens/history/history_screen.dart';
import 'package:codecore/providers/library_providers.dart';
import 'package:codecore/providers/releases_providers.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:codecore/core/import_row.dart';
import 'package:codecore/core/online/ytm_artist.dart';
import 'package:codecore/providers/ytm_catalog_providers.dart';
import 'package:codecore/services/online/catalog/ytm_catalog.dart';
import 'package:codecore/ui/screens/online/artist_page_screen.dart';
import 'package:codecore/ui/screens/online/artist_songs_screen.dart';
import 'package:codecore/ui/screens/library/artist_screen.dart';
import 'package:codecore/data/repositories/library_queries.dart' show ArtistSummary;
import 'package:codecore/ui/screens/releases/new_releases_screen.dart';
import 'package:codecore/core/podcast/podcast_models.dart';
import 'package:codecore/core/radio/radio_station.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/import_repository.dart';
import 'package:codecore/data/repositories/podcast_repository.dart';
import 'package:codecore/providers/podcast_discover_providers.dart';
import 'package:codecore/providers/second_opinion_providers.dart';
import 'package:codecore/services/online/enrich/enrichment_service.dart' show EnrichField;
import 'package:codecore/services/online/enrich/second_opinion.dart';
import 'package:codecore/ui/screens/import/import_detail_screen.dart';
import 'package:codecore/ui/screens/library/search_section_screen.dart';
import 'package:codecore/ui/screens/library/favorites_screen.dart';
import 'package:codecore/ui/screens/library/library_genres_screen.dart';
import 'package:codecore/ui/screens/releases/followed_artists_screen.dart';
import 'package:codecore/ui/screens/search/genre_screen.dart';
import 'package:drift/drift.dart' show Value;
import 'package:codecore/ui/screens/library/second_opinion_log_screen.dart';
import 'package:codecore/ui/screens/playlists/playlists_screen.dart';
import 'package:codecore/ui/screens/podcast/podcast_detail_screen.dart';
import 'package:codecore/ui/screens/podcast/episode_actions.dart' show showEpisodeActions;
import 'package:codecore/ui/screens/podcast/liked_episodes_screen.dart';
import 'package:codecore/ui/screens/podcast/podcast_chart_grid.dart';
import 'package:codecore/ui/screens/podcast/podcasts_screen.dart';
import 'package:codecore/ui/screens/radio/radio_station_row.dart';
import 'package:codecore/ui/theme/tokens.dart';
import 'package:codecore/ui/widgets/artist_avatar.dart';
import 'package:codecore/ui/widgets/playlist_sheet.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:codecore/core/audio/queue_id.dart';
import 'package:codecore/ui/screens/library/all_tracks_screen.dart';
import 'package:codecore/ui/screens/library/albums_screen.dart';
import 'package:codecore/ui/screens/library/artists_screen.dart';
import 'package:codecore/ui/screens/library/library_screen.dart';
import 'package:codecore/ui/screens/now_playing/now_playing_screen.dart';
import 'package:codecore/ui/screens/now_playing/queue_sheet.dart';
import 'package:codecore/ui/screens/playlists/add_tracks_screen.dart';
import 'package:codecore/ui/screens/search/search_screen.dart';
import 'package:codecore/providers/nav_providers.dart';
import 'package:codecore/ui/screens/share/track_picker_screen.dart';
import 'package:codecore/data/repositories/library_queries.dart' show AlbumSummary;
import 'package:codecore/ui/screens/library/album_detail_screen.dart';
import 'package:codecore/ui/screens/playlists/playlist_detail_screen.dart';
import 'package:codecore/ui/screens/smart/smart_playlist_screen.dart';
import 'package:codecore/data/repositories/smart_playlist_repository.dart';
import 'package:codecore/data/repositories/track_repository.dart';
import 'package:codecore/core/daylist/daylist_slots.dart';
import 'package:codecore/core/online/yt_types.dart' show YtResult;
import 'package:codecore/providers/daylist_providers.dart';
import 'package:codecore/services/daylist/daylist_builder.dart';
import 'package:codecore/services/online/catalog/ytm_radio_parser.dart' show RadioKind;
import 'package:codecore/services/shuffle_plus/suggestion_pool.dart' show SuggestionCandidate;
import 'package:codecore/ui/screens/daylist/daylist_card.dart';
import 'package:codecore/ui/screens/daylist/daylist_screen.dart';
import 'package:codecore/ui/screens/online/online_song_row.dart' show OnlineSongRow;
import 'package:codecore/ui/screens/settings/settings_screen.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/podcast_chart_fakes.dart';
import '../support/fake_ytm.dart';
import '../support/releases_support.dart';

class _Log extends SecondOpinionNotifier {
  @override
  SecondOpinionState build() => SecondOpinionState(log: [
        SecondOpinionLine(
            trackId: 1,
            title: 'Un titolo abbastanza lungo da andare in fondo',
            artist: 'Tizio',
            at: DateTime(2026),
            kind: SecondOpinionKind.confirmed,
            written: {EnrichField.lyrics, EnrichField.genre}),
      ]);
}

// 2,0x is the cap of the text scale (D-31). Home, genre, Registro, Da confermare
// and Da revisionare have their own 2,0x test; these are the rest of the perimeter.
void main() {
  final screens = <String, (Widget, bool)>{
    'library': (const Scaffold(body: LibraryScreen()), true),
    'all tracks': (const AllTracksScreen(), true),
    'search': (const SearchScreen(), true),
    'queue': (Scaffold(body: QueueSheet(scrollController: ScrollController())), true),
    'empty player': (const NowPlayingScreen(), false),
    'add tracks': (const AddTracksScreen(playlistId: 1), false),
    'track picker': (const TrackPickerScreen(), false),
  };
  // The other two sections of Search, also as the lite build has them (265.8).
  for (final (section, music) in const [('podcast', true), ('radio', true), ('podcast', false), ('radio', false)]) {
    testWidgets('search $section${music ? '' : ', without Music'} has no overflow at 200% text', (tester) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final h = await Harness.create(tester, tracks: 2);
      await h.pump(tester, const SearchScreen(), textScale: 2, extraOverrides: [searchHasMusicProvider.overrideWithValue(music)]);
      await tester.tap(find.byKey(ValueKey('search-section-$section')));
      await tester.runAsync(() => pumpEventQueue(times: 100));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);
      await h.dispose(tester);
    });
  }

  testWidgets('search podcast with chart and categories has no overflow at 200% on 360 dp', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester, tracks: 2);
    await h.pump(tester, const Scaffold(body: PodcastChartView()), textScale: 2, extraOverrides: podcastChartOverrides());
    await tester.pump(const Duration(milliseconds: 300));
    final tiles = find.byKey(const ValueKey('genre-1314'));
    for (var i = 0; i < 40 && tiles.evaluate().isEmpty; i++) {
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -500));
      await tester.pump(const Duration(milliseconds: 100));
    }
    // One column of categories: the long names are whole.
    expect(tester.getSize(tiles).width, greaterThan(300));
    expect(tester.takeException(), isNull);
    await h.dispose(tester);
  });

  for (final e in screens.entries) {
    testWidgets('${e.key} has no overflow at 200% text', (tester) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final h = await Harness.create(tester, tracks: 2);
      if (e.value.$2) {
        final rows = await tester.runAsync(() => h.db.select(h.db.tracks).get());
        await tester.runAsync(() => h.handler.playQueue([for (final i in rows!.map((t) => t.id).toList()) QueueId(i)], 0));
      }
      await h.pump(
        tester,
        MediaQuery(
          data: const MediaQueryData(size: Size(400, 800), textScaler: TextScaler.linear(2.0)),
          child: e.value.$1,
        ),
        locale: const Locale('it'),
      );
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 150)));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);
      await h.dispose(tester);
    });
  }

  // Fase 262.2: list rows grow with the text, on the narrowest phone.
  Future<int> seed(Harness h) async {
    await h.db.update(h.db.tracks).write(const TracksCompanion(genre: Value('Rock'), isFavorite: Value(true)));
    await GenrePickRepository(h.db).refresh();
    await h.db.into(h.db.followedArtists).insert(FollowedArtistsCompanion.insert(
        ytmId: 'UCf', name: 'Un artista seguito dal nome piuttosto lungo', followedAt: const Value(0)));
    final pl = await h.db.into(h.db.playlists).insert(PlaylistsCompanion.insert(name: 'Viaggio in macchina', createdAt: 0));
    await PodcastRepository(h.db).subscribe(
      'https://example.test/feed',
      PodcastFeed(title: 'Il Podcast di Alberto Angela', author: 'Alberto Angela', episodes: [
        PodcastEpisodeInfo(
            guid: 'g',
            title: 'Una puntata dal titolo piuttosto lungo davvero',
            audioUrl: 'https://example.test/1.mp3',
            publishedAt: DateTime(2026, 10, 1),
            duration: const Duration(minutes: 40)),
      ]),
      now: 0,
    );
    // Its heart, for «Episodi che mi piacciono».
    final episode = await h.db.select(h.db.podcastEpisodes).getSingle();
    final liked = await PodcastRepository(h.db).playableTrack(episode.id);
    await (h.db.update(h.db.tracks)..where((t) => t.id.equals(liked!.id))).write(const TracksCompanion(isFavorite: Value(true)));
    await SmartPlaylistRepository(h.db, TrackRepository(h.db)).create(name: 'Il mio rock preferito', rules: 'genre:"Rock"');
    // A listen today, so the History shows its calendar and a row.
    await PlayHistoryRepository(h.db).start(liked!.id, nowMs());
    final import = await ImportRepository(h.db).create(playlistId: pl, sourceName: 'Mood', rows: const [
      ImportRow(index: 0, title: 'Una canzone dal titolo lungo', artists: ['Band']),
    ]);
    return import;
  }

  final rows = <String, Widget Function(int importId)>{
    'library': (_) => const Scaffold(body: LibraryScreen()),
    'history': (_) => const HistoryScreen(),
    'all tracks': (_) => const AllTracksScreen(),
    'downloaded': (_) => const AllTracksScreen(downloadedNoPlaylist: true),
    'favorites': (_) => const FavoritesScreen(),
    'followed artists': (_) => const FollowedArtistsScreen(),
    'genres': (_) => const LibraryGenresScreen(),
    'genre': (_) => const GenreScreen(genre: 'rock'),
    'albums': (_) => const AlbumsScreen(),
    'artists': (_) => const ArtistsScreen(),
    'playlists': (_) => const PlaylistsScreen(),
    'import detail': (id) => ImportDetailScreen(importId: id),
    'second opinion log': (_) => const SecondOpinionLogScreen(),
    'podcasts': (_) => const PodcastsScreen(),
    'liked episodes': (_) => const LikedEpisodesScreen(onMenu: showEpisodeActions),
    'podcast detail': (_) => const PodcastDetailScreen(podcastId: 1),
    'album': (_) => const AlbumDetailScreen(
          album: AlbumSummary(
              albumKey: 'artist|album 0',
              title: 'Un album dal titolo davvero molto lungo',
              artist: 'Artist',
              variousArtists: false,
              trackCount: 2,
              durationMs: 370000,
              year: 2019,
              coverKey: null),
        ),
    'playlist': (_) => const PlaylistDetailScreen(playlist: Playlist(id: 1, name: 'Viaggio in macchina', createdAt: 0, updatedAt: 0)),
    'smart playlist': (_) => const SmartPlaylistScreen(id: 1),
    'radio and search rows': (_) => Scaffold(
          body: ListView(children: [
            RadioStationRow(
              station: const RadioStation(
                  id: 'r', name: 'Radio Vicina Uno', streamUrl: 'http://radio.test/r', state: 'Lombardia', codec: 'MP3', bitrate: 128),
              onTap: () {},
              onMore: () {},
            ),
            SearchResultRow(
              leading: const ArtistAvatar(name: 'Lucio Dalla', size: CcDims.rowCover, artistKey: 'lucio dalla'),
              title: 'Lucio Dalla e il suo nome per intero',
              subtitle: '3 album, 12 brani',
              onTap: () {},
            ),
          ]),
        ),
    'playlist sheet': (_) => Scaffold(
          body: Consumer(
            builder: (context, ref, _) => TextButton(
              onPressed: () => showPlaylistSheet(context),
              child: const Text('apri'),
            ),
          ),
        ),
  };
  for (final e in rows.entries) {
    testWidgets('${e.key} rows have no overflow at 200% on 360 dp', (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final h = await Harness.create(tester, tracks: 2);
      final importId = await tester.runAsync(() => seed(h));
      await h.pump(tester, e.value(importId!), textScale: 2, extraOverrides: [
        secondOpinionJobProvider.overrideWith(_Log.new),
        podcastGenresProvider.overrideWith((ref) async => const []),
        podcastChartProvider.overrideWith((ref, genre) async => const []),
      ]);
      Future<void> settle() async {
        // fixed wait: first database reads of each screen
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 150)));
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pump(const Duration(milliseconds: 300));
      }

      await settle();
      if (e.key == 'playlist sheet') {
        await tester.tap(find.text('apri'));
        await settle();
      }
      expect(tester.takeException(), isNull);
      await h.dispose(tester);
    });
  }

  const artist = YtmArtistRef(id: 'UCl', name: 'Lucio Corsi e la sua banda', audience: '25.9M ascoltatori mensili');
  final songs = [ytmSong('s1', 'Una canzone dal titolo piuttosto lungo davvero'), ytmSong('s2', 'Money')];
  final online = <String, Widget>{
    'new releases': const NewReleasesScreen(),
    'artist page': const ArtistPageScreen(artist: artist),
    'library artist page': const ArtistDetailScreen(
        artist: ArtistSummary(key: 'artist', name: 'Artist', trackCount: 2, albumCount: 2)),
    'artist songs': const ArtistSongsScreen(artist: artist, title: 'Brani più ascoltati', link: YtmBrowseLink('VL1', null)),
  };
  for (final e in online.entries) {
    testWidgets('${e.key} has no overflow at 200% on 360 dp', (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final h = await Harness.create(tester, tracks: 2);
      final checks = FakeChecks(h.db, h.store);
      await tester.runAsync(() => seedNewRelease(h.db, artist, 'MPREb_1', 'Un disco dal titolo molto lungo davvero'));
      await h.pump(tester, e.value, textScale: 2, extraOverrides: [
        checks.override,
        artistPageProvider.overrideWith((ref, id) async => CatalogResult(
              YtmArtistPage(ref: artist, description: 'Una band. ' * 20, shelves: [
                YtmSongShelf('Brani più ascoltati', songs, allSongs: const YtmBrowseLink('VL1', null)),
                const YtmReleaseShelf('Album', [YtmRelease(browseId: 'MPREb_2', title: 'The Wall', subtitle: '1979')]),
                const YtmArtistShelf('Ai fan potrebbe anche piacere', [YtmArtistRef(id: 'UC2', name: 'Roger Waters')]),
              ]),
              DateTime(2026, 10, 22),
            )),
        artistSongsProvider.overrideWith((ref, link) async => CatalogResult(songs, DateTime(2026, 10, 22))),
      ]);
      // fixed wait: first database reads of each screen
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 150)));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);
      await h.dispose(tester);
      checks.dispose();
    });
  }

  // Fase 264: short screens, with the keyboard open.
  Future<void> settleShort(WidgetTester tester) async {
    // fixed wait: the database answers on real time
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 150)));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
  }

  for (final (size, scale, keyboard) in const [
    (Size(360, 640), 2.0, 0.0),
    (Size(360, 640), 1.3, 300.0),
    (Size(800, 360), 1.0, 200.0),
  ]) {
    for (final (name, screen, override) in <(String, Widget, Override)>[
      ('followed', const FollowedArtistsScreen(), followedArtistsProvider.overrideWith((ref) => Stream.value(const []))),
      ('genres', const LibraryGenresScreen(), genreListProvider.overrideWith((ref) => Stream.value(const []))),
    ]) {
      testWidgets('$name empty fits $size x$scale keyboard $keyboard', (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
        final h = await Harness.create(tester);
        await h.pump(tester, screen, textScale: scale, extraOverrides: [override]);
        await settleShort(tester);
        expect(tester.takeException(), isNull);
        await h.dispose(tester);
      });
    }
  }

  for (final (name, screen) in <(String, Widget)>[
    ('all tracks', const AllTracksScreen()),
    ('downloaded', const AllTracksScreen(downloadedNoPlaylist: true)),
    ('favorites', const FavoritesScreen()),
    ('genres', const LibraryGenresScreen()),
  ]) {
    for (final (size, scale, keyboard) in const [(Size(800, 360), 1.0, 200.0), (Size(360, 800), 2.0, 320.0)]) {
      testWidgets('$name $size x$scale with the keyboard: rows and «Cancella ricerca» are reachable', (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final h = await Harness.create(tester, tracks: 3);
        await tester.runAsync(
          () async {
            await h.db.update(h.db.tracks).write(const TracksCompanion(genre: Value('Rock'), isFavorite: Value(true)));
            await GenrePickRepository(h.db).refresh();
          },
        );
        final rows = await tester.runAsync(() => h.db.select(h.db.tracks).get());
        await h.pump(tester, screen, textScale: scale, extraOverrides: [
          downloadedNoPlaylistProvider.overrideWith((ref, q) => Stream.value(q.text.isEmpty ? rows! : const [])),
        ]);
        await settleShort(tester);
        tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
        await settleShort(tester);
        expect(tester.takeException(), isNull);
        final row = find.text(name == 'genres' ? 'Rock' : 'Song 0');
        // Not a drag: a row is draggable on the desktop the tests run on.
        await tester.ensureVisible(find.text(name == 'genres' ? 'Rock' : 'Song 0', skipOffstage: false));
        await settleShort(tester);
        expect(tester.getTopLeft(row).dy, lessThan(size.height - keyboard));
        await tester.ensureVisible(find.byType(TextField, skipOffstage: false));
        await settleShort(tester);
        await tester.enterText(find.byType(TextField), 'zzz');
        await tester.pump(const Duration(milliseconds: 400));
        await settleShort(tester);
        final clear = find.widgetWithText(FilledButton, 'Cancella ricerca');
        await tester.ensureVisible(find.widgetWithText(FilledButton, 'Cancella ricerca', skipOffstage: false));
        await settleShort(tester);
        expect(clear.hitTestable(), findsOneWidget);
        expect(tester.takeException(), isNull);
        await h.dispose(tester);
      });
    }
  }

  for (final (name, child, size) in <(String, Widget, Size)>[
    ('daylist page', const DaylistScreen(), const Size(360, 800)),
    ('daylist page', const DaylistScreen(), const Size(320, 640)),
    ('daylist card', const Scaffold(body: SingleChildScrollView(child: DaylistCard())), const Size(360, 800)),
    ('daylist settings', const Scaffold(body: SettingsScreen(initial: SettingsPage.daylist)), const Size(360, 800)),
  ]) {
    testWidgets('$name has no overflow at 200% on ${size.width.round()} dp', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final h = await Harness.create(tester, tracks: 3);
      final rows = (await tester.runAsync(() => h.db.select(h.db.tracks).get()))!;
      await h.pump(tester, child, textScale: 2, extraOverrides: [
        daylistProvider.overrideWith(() => _Daylist(rows)),
        daylistClockProvider.overrideWithValue(() => DateTime(2026, 12, 15, 23)),
      ]);
      await tester.pump(const Duration(milliseconds: 300));
      if (name == 'daylist page') {
        // The rows are below the fold and lazy; overflow is only reported once painted.
        await tester.scrollUntilVisible(find.byType(OnlineSongRow), 200, scrollable: find.byType(Scrollable).first);
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.byType(OnlineSongRow), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
      if (name == 'daylist card') {
        for (final line in ['4 brani', 'cambia alle 05:00']) {
          // All of it laid out: as tall as the same text with no line or wrap limit.
          final shown = tester.renderObject<RenderParagraph>(find.text(line));
          final whole = TextPainter(text: shown.text, textDirection: TextDirection.ltr, textScaler: shown.textScaler)
            ..layout(maxWidth: shown.size.width);
          expect(shown.size.height, greaterThanOrEqualTo(whole.height), reason: line);
          expect(whole.width, lessThanOrEqualTo(shown.size.width + 0.5), reason: line);
          whole.dispose();
        }
      }
      if (name == 'daylist settings') {
        final hour = tester.renderObject<RenderParagraph>(find.text('22:00'));
        expect(hour.getMaxIntrinsicWidth(double.infinity), lessThanOrEqualTo(hour.size.width + 0.5), reason: 'not clipped');
      }
      await h.dispose(tester);
    });
  }
}

class _Daylist extends DaylistNotifier {
  _Daylist(this.rows);
  final List<Track> rows;

  @override
  Future<DaylistState?> build() async => DaylistState(
    result: DaylistResult(
      slotIndex: 5,
      items: [
        for (final t in rows) DaylistItem.own(t),
        DaylistItem.suggested(const SuggestionCandidate(
          YtResult(id: 'v1', title: 'Un brano suggerito dal titolo lungo', channel: 'Un canale dal nome lungo', duration: Duration(seconds: 90)),
          's',
          RadioKind.song,
        )),
      ],
      genres: const ['lo-fi', 'jazz', 'soul'],
      tooFew: false,
    ),
    slot: DaylistConfig.defaults().slots[5],
    slotIndex: 5,
    nextChange: DateTime(2026, 12, 16),
  );
}

