import 'package:codecore/core/audio/queue_id.dart';
import 'package:codecore/data/repositories/podcast_repository.dart';
import 'package:codecore/data/repositories/tag_repository.dart';
import 'package:codecore/providers/jam_providers.dart';
import 'package:codecore/providers/podcast_discover_providers.dart';
import 'package:codecore/providers/ytm_catalog_providers.dart';
import 'package:codecore/services/jam/jam_models.dart';
import 'package:codecore/core/online/ytm_artist.dart';
import 'package:codecore/services/online/catalog/ytm_catalog.dart';
import 'package:codecore/core/podcast/podcast_models.dart';
import 'package:codecore/ui/screens/jam/jam_screen.dart';
import 'package:codecore/ui/screens/library/all_tracks_screen.dart';
import 'package:codecore/ui/screens/library/library_check_screen.dart';
import 'package:codecore/ui/screens/memory/memory_screen.dart';
import 'package:codecore/ui/screens/memory/memory_widgets.dart';
import 'package:codecore/l10n/app_localizations.dart';
import 'package:codecore/ui/screens/now_playing/queue_sheet.dart';
import 'package:codecore/ui/screens/online/artist_page_screen.dart';
import 'package:codecore/ui/screens/podcast/podcast_detail_screen.dart';
import 'package:codecore/ui/screens/podcast/podcasts_screen.dart';
import 'package:codecore/ui/screens/releases/new_releases_screen.dart';
import 'package:codecore/ui/screens/settings/settings_screen.dart';
import 'package:codecore/ui/screens/stats/stats_screen.dart';
import 'package:codecore/ui/screens/tags/tags_screen.dart';
import 'package:codecore/core/theme/cc_colors.dart';
import 'package:codecore/ui/widgets/segmented_blocks.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/fake_ytm.dart';
import '../support/memory_fakes.dart';
import '../support/results_host.dart';
import '../support/search_input.dart';

/// Every screen of the redesign at 150 % text, 360x780, each in one of the three themes:
/// nothing may overflow, and every block label stays inside the screen.
class _FakeJam extends JamController {
  @override
  JamUiState build() => const JamUiState(
        phase: JamPhase.active,
        role: JamRole.host,
        peerName: 'Telefono con un nome molto lungo',
        peerId: 'peer',
        jam: JamState(
          version: 1,
          items: [
            JamItem(id: 1, ownerDeviceId: 'host', title: 'Una canzone dal titolo davvero lungo', ext: 'mp3', artist: 'Band', durationMs: 180000),
          ],
          currentIndex: 0,
          playing: true,
          hostDeviceId: 'host',
          outputDeviceId: 'host',
        ),
      );
}

void main() {
  final themes = <String, CcColors>{
    'Notte viola': CcColors.notte.copyWith(accent: const Color(0xFF9B7BFF)),
    'OLED ambra': CcColors.oled.copyWith(accent: const Color(0xFFFFB300)),
    'Chiaro rosa': CcColors.chiaro.copyWith(accent: const Color(0xFFE91E63)),
  };
  // Built after seeding: the podcast id and the jam override come from it.
  final screens = <String, Widget Function(int podcastId)>{
    'Stats': (_) => const StatsScreen(),
    'LibraryCheck': (_) => const LibraryCheckScreen(),
    'NewReleases': (_) => const NewReleasesScreen(),
    'Podcasts': (_) => const PodcastsScreen(),
    'PodcastDetail': (id) => PodcastDetailScreen(podcastId: id),
    'Memory': (_) => const MemoryScreen(),
    'TagTracks': (_) => const TagTracksScreen(name: 'Live'),
    'QueueSheet': (_) => QueueSheet(scrollController: ScrollController()),
    'Jam': (_) => const JamScreen(),
    'AllTracks': (_) => const AllTracksScreen(),
    'Settings': (_) => const SettingsScreen(),
  };
  // Colours do not change the layout: one theme per screen, in rotation, keeps all three exercised.
  for (final (i, s) in screens.entries.indexed) {
    final t = themes.entries.elementAt(i % themes.length);
    testWidgets('${s.key} at 150 % in ${t.key}', (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final h = await Harness.create(tester, tracks: 6);
      // Real data, so the real layouts are drawn: a tag with tracks, a queue,
      // a podcast with an author, an active jam. Search and the online artist
      // page are not here (plan 2.4).
      final podcastId = (await tester.runAsync(() async {
        final ids = [for (final r in await h.db.select(h.db.tracks).get()) r.id];
        final tag = await TagRepository(h.db).create('Live');
        await TagRepository(h.db).assign(ids, tag);
        await h.handler.playQueue([for (final i in ids) QueueId(i)], 0);
        return PodcastRepository(h.db).subscribe(
          'https://x/feed',
          const PodcastFeed(title: 'Un podcast con un titolo molto lungo', author: 'Autrice Lunga', episodes: []),
          now: 1,
        );
      }))!;
      await h.pump(tester, Scaffold(body: s.value(podcastId)),
          textScale: 1.5, colors: t.value, extraOverrides: [
            jamProvider.overrideWith(_FakeJam.new),
            // Never a request to Apple from the Podcasts page.
            podcastGenresProvider.overrideWith((ref) async => const []),
            podcastChartProvider.overrideWith((ref, genre) async => const []),
          ]);
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.takeException(), isNull);
      for (final blocks in find.byWidgetPredicate((w) => w is SegmentedBlocks).evaluate()) {
        for (final text in find.descendant(of: find.byWidget(blocks.widget), matching: find.byType(Text)).evaluate()) {
          final r = tester.getRect(find.byWidget(text.widget));
          expect(r.left, greaterThanOrEqualTo(0));
          expect(r.right, lessThanOrEqualTo(360), reason: 'a block label leaves the screen');
        }
      }
      await h.dispose(tester);
    });
  }

  // The matrix above renders Memoria on an unselected tab (empty). Here it is
  // shown for real, tall enough that every section is laid out.
  for (final t in themes.entries) {
    testWidgets('Memory (shown) at 150 % in ${t.key}', (tester) async {
      tester.view.physicalSize = const Size(360, 6000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final h = await Harness.create(tester);
      await tester.runAsync(() => seedMemory(h.db,
          playlistName: 'Una playlist con un nome davvero molto molto lungo da non stare in una riga',
          suffix: ' con un titolo lunghissimo che non entra in una riga'));
      await h.pump(tester, const MemoryScreen(),
          textScale: 1.5, colors: t.value, extraOverrides: memoryOverrides(FakeMemoryActions(), memoryDisk));
      for (var i = 0; i < 5; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.text('Cache generale'), findsOneWidget); // one «Svuota» row per cache since phase 186
      expect(find.text('Mai ascoltati'), findsOneWidget);
      expect(find.text('Strumenti'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await h.dispose(tester);
    });
  }

  // 2,0x (the cap, D-31) in the six languages: «Svuota» under a size on the right
  // edge, a long title that wraps instead of being cut.
  const long = 'Sicherungskopie vor der Wiederherstellung';
  for (final lang in ['it', 'en', 'de', 'es', 'fr', 'pt']) {
    testWidgets('Memory rows at 200 % in $lang', (tester) async {
      tester.view.physicalSize = const Size(360, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final h = await Harness.create(tester);
      final label = lookupAppLocalizations(Locale(lang)).streamCacheClear;
      Widget clear() => TextButton(onPressed: () {}, child: Text(label));
      await h.pump(
        tester,
        Scaffold(
          body: ListView(
            children: [
              WeightRow(title: long, subtitle: long, bytes: 5, trailing: clear()),
              WeightRow(leading: const IconBox(Icons.folder), title: long, bytes: 5, fraction: 1, trailing: clear()),
              const WeightRow(title: 'a', bytes: 5),
            ],
          ),
        ),
        textScale: 2,
        locale: Locale(lang),
      );
      expect(tester.takeException(), isNull);
      final sizes = find.text('5 B');
      expect(sizes, findsNWidgets(3));
      for (var i = 0; i < 3; i++) {
        expect(tester.getTopRight(sizes.at(i)).dx, 360 - 16);
      }
      final title = tester.renderObject<RenderParagraph>(find.text(long).first);
      expect(title.didExceedMaxLines, isFalse);
      expect(title.size.height, greaterThan(tester.getSize(sizes.first).height * 1.5));
      // With the leading square the title has under 120 dp: the column drops below it.
      expect(
        tester.getTopLeft(sizes.at(1)).dy,
        greaterThanOrEqualTo(tester.getBottomLeft(find.text(long).at(2)).dy),
      );
      await h.dispose(tester);
    });
  }

  // Search with results and the online artist page, long names, tall view.
  const longName = 'Un artista dal nome davvero molto molto lungo da non stare in una riga';
  final artistPage = YtmArtistPage(
    ref: const YtmArtistRef(id: 'UCx', name: longName, audience: '25.9M ascoltatori mensili'),
    description: 'Una band inglese. ' * 20,
    shelves: [
      YtmSongShelf('Brani più ascoltati', [ytmSong('s1', 'Una canzone dal titolo lunghissimo che non entra')],
          allSongs: const YtmBrowseLink('VLOLAK', null)),
      const YtmReleaseShelf('Album', [
        YtmRelease(browseId: 'MPREb_1', title: 'Un album dal titolo lunghissimo', subtitle: 'Album • 1979'),
      ], more: YtmBrowseLink('MPAD', 'p')),
      const YtmArtistShelf('Ai fan potrebbe anche piacere', [YtmArtistRef(id: 'UC2', name: 'Roger Waters')]),
    ],
  );
  for (final t in themes.entries) {
    testWidgets('Search results at 150 % in ${t.key}', (tester) async {
      tester.view.physicalSize = const Size(360, 3000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final h = await Harness.create(tester, tracks: 4);
      await h.pump(tester, const ResultsHost(), textScale: 1.5, colors: t.value);
      typeSearch(tester, 'Song');
      for (var i = 0; i < 5; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 80)));
        await tester.pump(const Duration(milliseconds: 400));
      }
      expect(find.text('Brani'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await h.dispose(tester);
    });

    testWidgets('Online artist page at 150 % in ${t.key}', (tester) async {
      tester.view.physicalSize = const Size(360, 3000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final h = await Harness.create(tester);
      await h.pump(tester, ArtistPageScreen(artist: artistPage.ref),
          textScale: 1.5,
          colors: t.value,
          extraOverrides: [
            artistPageProvider.overrideWith((ref, id) async => CatalogResult(artistPage, DateTime(2026, 10, 22))),
          ]);
      for (var i = 0; i < 3; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 120)));
        await tester.pump(const Duration(milliseconds: 300));
      }
      expect(find.text('Brani più ascoltati'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await h.dispose(tester);
    });
  }
}
