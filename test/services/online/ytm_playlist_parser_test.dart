import 'dart:convert';
import 'dart:io';

import 'package:codecore/services/online/catalog/catalog_cache.dart';
import 'package:codecore/services/online/catalog/innertube_client.dart';
import 'package:codecore/services/online/catalog/ytm_catalog.dart';
import 'package:codecore/services/online/catalog/ytm_playlist_parser.dart';
import 'package:codecore/services/online/ytdlp/youtube_service.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/temp_dir.dart';

Map fixture() =>
    jsonDecode(File('test/fixtures/innertube/ytm_playlists.json').readAsStringSync()) as Map;

class _Adapter implements HttpClientAdapter {
  final sent = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<List<int>>? requestStream,
      Future<void>? cancelFuture) async {
    sent.add(options);
    return ResponseBody.fromString(jsonEncode(fixture()), 200,
        headers: {Headers.contentTypeHeader: [Headers.jsonContentType]});
  }

  @override
  void close({bool force = false}) {}
}

class _NoYtDlp implements YoutubeService {
  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError('$invocation');
}

void main() {
  test('playlists are read from the live answer: url, title, author, picture', () {
    final hits = parsePlaylistSearch(fixture());
    expect(hits, hasLength(6));
    final first = hits.first;
    expect(first.url, 'https://www.youtube.com/playlist?list=PLKF4F4n54F99H4YEa9bBmNC-xCXmNaW5B');
    expect(first.title, 'Japanese Lofi for Coding 💻✨ Deep Focus & Flow-State');
    expect(first.author, 'Sorameji Lofi');
    expect(first.thumbnailUrl, startsWith('https://i.ytimg.com/'));
    expect(hits.every((h) => h.url.startsWith('https://www.youtube.com/playlist?list=PL')), isTrue);
  });

  test('empty, foreign or damaged answers are an empty list, not an exception', () {
    expect(parsePlaylistSearch({}), isEmpty);
    expect(parsePlaylistSearch({'contents': {}}), isEmpty);
    expect(parsePlaylistSearch({'contents': 'x'}), isEmpty);
    expect(parsePlaylistSearch({'contents': {'tabbedSearchResultsRenderer': {}}}), isEmpty);
    final broken = {
      'contents': {
        'tabbedSearchResultsRenderer': {
          'a': [
            {'musicResponsiveListItemRenderer': {'flexColumns': 'x', 'navigationEndpoint': 5}},
            {'musicResponsiveListItemRenderer': <String, Object?>{}},
          ],
        },
      },
    };
    expect(parsePlaylistSearch(broken), isEmpty);
  });

  test('odd ids, non-string page types, blank titles and duplicates are skipped', () {
    Map item(Object id, Object type, String title) => {
          'musicResponsiveListItemRenderer': {
            'flexColumns': [
              {'musicResponsiveListItemFlexColumnRenderer': {'text': {'runs': [{'text': title}]}}},
            ],
            'navigationEndpoint': {
              'browseEndpoint': {
                'browseId': id,
                'browseEndpointContextSupportedConfigs': {
                  'browseEndpointContextMusicConfig': {'pageType': type},
                },
              },
            },
          },
        };
    final data = {
      'contents': {
        'tabbedSearchResultsRenderer': {
          'a': [
            item('VLPLx&list=evil', 'MUSIC_PAGE_TYPE_PLAYLIST', 'Bad id'),
            item('VLPL1', 5, 'Number type'),
            item('VLPL2', 'MUSIC_PAGE_TYPE_PLAYLIST', '   '),
            item('VLPL3', 'MUSIC_PAGE_TYPE_PLAYLIST', ' Good '),
            item('VLPL3', 'MUSIC_PAGE_TYPE_PLAYLIST', 'Same again'),
          ],
        },
      },
    };
    final hits = parsePlaylistSearch(data);
    expect(hits.map((h) => h.title), ['Good']);
  });

  test('the catalog asks with the playlists filter and the shelf mask', () async {
    final dir = tempDir('cc_playlists_');
    final adapter = _Adapter();
    final cache = CatalogCache(file: () async => File('${dir.path}/c.json'));
    final catalog = YtmCatalog(InnerTubeClient(Dio()..httpClientAdapter = adapter), _NoYtDlp(), cache);
    final hits = await catalog.searchPlaylists('lofi', 'en');
    await cache.dispose();

    expect(hits, hasLength(6));
    final sent = adapter.sent.single;
    expect((sent.data as Map)['params'], playlistsFilter);
    expect(sent.headers['X-Goog-FieldMask'], playlistsMask);
  });
}
