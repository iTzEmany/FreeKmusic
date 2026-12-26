// Fase 265 (265.1): the music results must not change with the three sections.
import 'package:codecore/core/online/yt_types.dart' show YtResult;
import 'package:codecore/core/online/ytm_artist.dart';
import 'package:codecore/providers/youtube_providers.dart';
import 'package:codecore/providers/ytm_catalog_providers.dart';
import 'package:codecore/services/online/catalog/ytm_album_search.dart';
import 'package:codecore/services/online/catalog/ytm_playlist_parser.dart';
import 'package:codecore/ui/screens/search/search_screen.dart';
import 'package:dio/dio.dart' show CancelToken;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';
import '../support/fake_youtube.dart';
import '../support/fake_ytm.dart';

/// One sure song and one unrelated video per query.
class _Youtube extends FakeYoutube {
  @override
  Future<List<YtResult>> search(String query) async {
    calls.add('youtube:$query');
    return [const YtResult(id: 'y1', title: 'Something else', channel: 'Chan', duration: Duration(minutes: 3))];
  }

  @override
  Future<List<YtResult>> searchSongs(String query, {int limit = 5}) async {
    calls.add('music:$query:$limit');
    return [ytmSong('m1', query, artist: 'Daft Punk', seconds: 180)];
  }
}

const _artist = YtmArtistRef(id: 'UCx', name: 'Some Artist');

class _Catalog extends FakeCatalog {
  _Catalog() : super((_) async => null);

  int rows = 0;

  @override
  Future<List<YtmArtistRef>> searchArtists(String query, String hl, {CancelToken? cancel}) async {
    rows++;
    return const [_artist];
  }

  @override
  Future<List<YtmAlbumHit>> searchAlbums(String query, String hl, {CancelToken? cancel}) async {
    rows++;
    return const [(release: YtmRelease(browseId: 'MPREb_1', title: 'Some Album', subtitle: 'Album'), artist: _artist)];
  }

  @override
  Future<List<YtmPlaylistHit>> searchPlaylists(String query, String hl, {CancelToken? cancel}) async {
    rows++;
    return const [(url: 'https://www.youtube.com/playlist?list=PL1', title: 'Some Mix', author: 'Ann', thumbnailUrl: null)];
  }
}

Future<void> _settle(WidgetTester tester) async {
  await tester.runAsync(() => pumpEventQueue(times: 100));
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  for (final query in ['daft punk', 'one more time', 'around the world']) {
    testWidgets('«$query»: the network waits for Enter or a tap, then the same sections in the same order', (tester) async {
      tester.view.physicalSize = const Size(400, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final h = await Harness.create(tester, tracks: 2);
      final svc = _Youtube();
      final catalog = _Catalog();
      await h.pump(tester, const SearchScreen(), extraOverrides: [
        youtubeServiceProvider.overrideWithValue(svc),
        ytmCatalogProvider.overrideWithValue(catalog),
      ]);
      await tester.enterText(find.byType(TextField), query);
      await _settle(tester);
      expect(find.text('Cerca online: $query'), findsOneWidget);
      expect(svc.calls, isEmpty);
      expect(catalog.rows, 0);

      await tester.tap(find.text('Cerca online: $query'));
      await _settle(tester);
      await _settle(tester);
      expect(svc.calls, unorderedEquals(['music:$query:10', 'youtube:$query']));

      final sections = ['Artisti', 'Album', 'Playlist', 'Migliori risultati', 'Altri risultati (1)'];
      final tops = [for (final s in sections) tester.getTopLeft(find.text(s).first).dy];
      expect(tops, orderedEquals([...tops]..sort()), reason: '$sections');
      for (final title in [query, 'Some Artist', 'Some Album', 'Some Mix']) {
        expect(find.text(title), findsWidgets, reason: title);
      }
      expect(find.text('Something else'), findsNothing, reason: 'behind «Altri risultati»');
      await h.dispose(tester);
    });
  }
}
