import 'package:codecore/core/audio/queue_id.dart';
// Flutter's accessibility guidelines on the main screens, as they are TODAY
// (38.6). Every failure is listed in an exception map, so the test is green now
// and goes red when a NEW failure appears; phase 40 shrinks the maps.
import 'package:codecore/ui/screens/home/home_screen.dart' show clockProvider;
import 'package:codecore/ui/screens/library/albums_screen.dart';
import 'package:codecore/ui/screens/library/all_tracks_screen.dart';
import 'package:codecore/ui/screens/library/artists_screen.dart';
import 'package:codecore/ui/screens/library/library_screen.dart';
import 'package:codecore/ui/screens/now_playing/now_playing_screen.dart';
import 'package:codecore/ui/screens/podcast/podcast_chart_grid.dart';
import 'package:codecore/ui/screens/podcast/podcasts_screen.dart';
import 'package:codecore/ui/screens/radio/radio_screen.dart';
import 'package:codecore/ui/screens/playlists/playlists_screen.dart';
import 'package:codecore/ui/screens/search/search_screen.dart';
import 'package:codecore/ui/screens/settings/settings_screen.dart';
import 'package:codecore/ui/shell/app_shell.dart';
import 'package:codecore/ui/widgets/shuffle_button.dart' show ShufflePill;
import 'package:codecore/core/platform.dart' show debugIsDesktopOverride;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:codecore/core/clock.dart';
import 'package:codecore/core/online/ytm_artist.dart';
import 'package:codecore/data/repositories/library_queries.dart';
import 'package:codecore/data/repositories/playlist_repository.dart';
import 'package:codecore/providers/ytm_catalog_providers.dart';
import 'package:codecore/services/online/catalog/ytm_catalog.dart';
import 'package:codecore/ui/screens/library/album_detail_screen.dart';
import 'package:codecore/ui/screens/library/artist_screen.dart';
import 'package:codecore/ui/screens/library/favorites_screen.dart';
import 'package:codecore/ui/screens/online/artist_page_screen.dart';
import 'package:codecore/ui/screens/playlists/playlist_detail_screen.dart';
import '../support/fake_ytm.dart';
import 'package:codecore/ui/screens/history/history_screen.dart';
import '../support/history_shot_data.dart';
import '../support/app_harness.dart';
import '../support/podcast_chart_fakes.dart';
import '../support/refactor_screens.dart';
import 'package:codecore/core/theme/cc_colors.dart';
import 'package:codecore/ui/theme/app_theme.dart';

/// Failure counts per node: its tooltip or label, else 'unnamed'. A line that
/// cannot be parsed becomes its own key, so it fails loudly.
Map<String, int> _failures(Evaluation e) {
  if (e.passed) return {};
  final lines = e.reason!.split('\n');
  final nodes = lines.where((l) => l.startsWith('SemanticsNode#')).toList();
  final marker = RegExp(
    'expected tap|expected tappable|expected contrast',
    caseSensitive: false,
  );
  final total = lines.where(marker.hasMatch).length;
  expect(
    nodes.length,
    total,
    reason: 'unparsed guideline output:\n${e.reason}',
  );
  final counts = <String, int>{};
  for (final line in nodes) {
    final name =
        RegExp(r'tooltip: "([^"]*)"').firstMatch(line)?.group(1) ??
        RegExp(r'label: "([^"]*)"').firstMatch(line)?.group(1) ??
        (line.contains('Rect.fromLTRB(') ? 'unnamed' : 'unparsed: $line');
    counts[name] = (counts[name] ?? 0) + 1;
  }
  return counts;
}

/// Every failure that exists today, per (screen, guideline). Known defects:
/// phase 40 (D-14 and the tap-target work) removes entries as it fixes them.
const _known = <(String, String), Map<String, int>>{
  // Empty since 222.3: the speed chip (the last one) got its 48 dp hit area.
};

const _onlineArtist = YtmArtistRef(id: 'UCa', name: 'Artist');

/// Stands for the playlist page: the playlist is created in the body, its row does not exist before.
class _PlaylistPage extends StatelessWidget {
  const _PlaylistPage();

  @override
  Widget build(BuildContext context) => const SizedBox();
}

void main() {
  const album = AlbumDetailScreen(
    album: AlbumSummary(
      albumKey: 'artist|album 0', title: 'Album 0', artist: 'Artist', variousArtists: false,
      trackCount: 2, durationMs: 370000, year: 2019, coverKey: null,
    ),
  );
  const artist = ArtistDetailScreen(artist: ArtistSummary(key: 'artist', name: 'Artist', trackCount: 3, albumCount: 2));
  const collections = <String, Widget>{
    'album': album,
    'artist': artist,
    'artist online': ArtistPageScreen(artist: _onlineArtist),
    'favourites': FavoritesScreen(),
    'playlist': _PlaylistPage(),
  };
  final screens = <String, Widget>{
    'shell (home, mini player, dock)': const AppShell(),
    'now playing': const NowPlayingScreen(),
    'all tracks': const AllTracksScreen(),
    'library': const Scaffold(body: LibraryScreen()),
    'albums': const AlbumsScreen(),
    'artists': const ArtistsScreen(),
    'playlists': const PlaylistsScreen(),
    'settings': const Scaffold(body: SettingsScreen()),
    'search podcasts': const Scaffold(body: PodcastChartView()),
    'library podcasts': const PodcastsScreen(),
    'library radio': const RadioScreen(),
    'history': const HistoryScreen(),
    ...collections,
  };
  final guidelines = <String, AccessibilityGuideline>{
    'androidTapTarget': androidTapTargetGuideline,
    'labeledTapTarget': labeledTapTargetGuideline,
    'textContrast': textContrastGuideline,
  };
  // 157.6: on the desktop the floor is 36 px (D-720; the phone keeps 48 dp),
  // reported under the same key so the exception map stays one.
  final desktopGuidelines = <String, AccessibilityGuideline>{
    ...guidelines,
    'androidTapTarget': const MinimumTapTargetGuideline(size: Size(36, 36), link: 'D-720'),
  };
  // 150.5: the desktop shell (home, library) at 1280 px, before the refactor.
  final desktopScreens = <String, Widget>{
    'desktop shell (home, sidebar, player bar)': const AppShell(),
    'desktop library': const Scaffold(body: LibraryScreen()),
    'desktop albums': const AlbumsScreen(),
    'desktop artists': const ArtistsScreen(),
    'desktop playlists': const PlaylistsScreen(),
    'desktop search': const Scaffold(body: SearchScreen()),
    'desktop settings': const Scaffold(body: SettingsScreen()),
    'desktop now playing': const NowPlayingScreen(),
    'desktop search podcasts': const Scaffold(body: PodcastChartView()),
    'desktop history': const HistoryScreen(),
    for (final c in collections.entries) 'desktop ${c.key}': c.value,
  };
  final all = [
    for (final s in screens.entries) (s.key, s.value, false),
    for (final s in desktopScreens.entries) (s.key, s.value, true),
  ];
  for (final (name, screen, desktop) in all) {
    for (final g in (desktop ? desktopGuidelines : guidelines).entries) {
      testWidgets('$name: ${g.key}', (tester) async {
        // Phone: 48 dp targets; desktop: the dense ones, as the app shows them.
        debugIsDesktopOverride = desktop;
        addTearDown(() => debugIsDesktopOverride = null);
        final sem = tester.ensureSemantics();
        // A tear-down would run after the handle check, so dispose in finally.
        try {
          tester.view.physicalSize = desktop ? const Size(1280, 800) : const Size(400, 800);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          final h = await Harness.create(tester, tracks: 3);
          final ids = (await tester.runAsync(
            () => h.db.select(h.db.tracks).get(),
          ))!.map((t) => t.id).toList();
          await tester.runAsync(() => h.handler.playQueue([for (final i in ids) QueueId(i)], 0));
          if (screen is HistoryScreen) {
            nowMsOverride = () => historyShotNow.millisecondsSinceEpoch;
            addTearDown(() => nowMsOverride = null);
            await tester.runAsync(() => seedHistory(h.db, ids));
          }
          var page = screen;
          if (collections.containsValue(screen)) {
            await tester.runAsync(() => h.db.customStatement('UPDATE tracks SET is_favorite = 1'));
          }
          if (screen is _PlaylistPage) {
            final list = (await tester.runAsync(() async {
              final repo = PlaylistRepository(h.db);
              final id = await repo.create('Notte');
              await repo.addTracks(id, ids);
              return (h.db.select(h.db.playlists)..where((p) => p.id.equals(id))).getSingle();
            }))!;
            page = PlaylistDetailScreen(playlist: list);
          }
          await h.pump(
            tester,
            page,
            extraOverrides: [
              clockProvider.overrideWithValue(() => DateTime(2026, 1, 1, 14)),
              ...podcastChartOverrides(),
              artistPageProvider.overrideWith(
                (ref, id) async => CatalogResult(
                  YtmArtistPage(
                    ref: _onlineArtist,
                    shelves: [
                      YtmSongShelf('Brani', [ytmSong('o1', 'Online song', artist: 'Artist')]),
                      YtmReleaseShelf('Album', const [YtmRelease(browseId: 'MPREb_1', title: 'Record', subtitle: '2001')]),
                    ],
                  ),
                  DateTime(2026, 1, 1),
                ),
              ),
            ],
          );
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 100)),
          );
          await tester.pump(const Duration(milliseconds: 500));
          // The page is loaded, not its skeleton.
          if (collections.containsValue(screen)) expect(find.byType(ShufflePill), findsWidgets);
          final e = await g.value.evaluate(tester);
          final found = _failures(e);
          expect(
            found,
            _known[(name, g.key)] ?? <String, int>{},
            reason: 'a new failure, or one fixed: update the exception list',
          );
          await h.dispose(tester);
        } finally {
          sem.dispose();
        }
      });
    }
  }
  // 280.1: the screens of the album/Daylist/import/devices refactor, phone and
  // PC, both themes, with no exception. Those of 276 are above in dark.
  for (final name in refactorScreens) {
    for (final light in [if (!refactorScreens276.contains(name)) false, true]) {
      for (final desktop in [false, true]) {
        testWidgets('${desktop ? 'desktop ' : ''}$name, ${light ? 'light' : 'dark'}: guidelines', (tester) async {
          debugIsDesktopOverride = desktop;
          addTearDown(() => debugIsDesktopOverride = null);
          final sem = tester.ensureSemantics();
          try {
            // Tall, so the guidelines see the whole page (they skip what is off screen).
            tester.view.physicalSize = desktop ? const Size(1280, 1600) : const Size(400, 1600);
            tester.view.devicePixelRatio = 1;
            addTearDown(tester.view.reset);
            final h = await Harness.create(tester, tracks: 3);
            await pumpRefactorScreen(tester, h, name,
                colors: light ? buildPalette(AppThemeId.chiaro, CcAccent.viola) : CcColors.notte);
            expect(tester.takeException(), isNull);
            final found = {
              for (final g in (desktop ? desktopGuidelines : guidelines).entries)
                if (_failures(await g.value.evaluate(tester)) case final f when f.isNotEmpty) g.key: f,
            };
            expect(found, isEmpty);
            await h.dispose(tester);
          } finally {
            sem.dispose();
          }
        });
      }
    }
  }

}
