import 'dart:io';

import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/cover_rows_repository.dart';
import 'package:codecore/services/covers/cover_store.dart';
import 'package:codecore/services/net/web_client.dart';
import 'package:codecore/services/online/catalog/cover_fetcher.dart';
import 'package:codecore/services/online/catalog/deezer_client.dart';
import 'package:codecore/services/online/catalog/itunes_client.dart';
import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/temp_dir.dart';

class _Web implements WebClient {
  _Web(this.bytes);
  List<int>? bytes;
  final urls = <String>[];
  Object? error;

  @override
  Future<List<int>?> getBytes(String url, {int maxBytes = 0, CancelToken? cancel}) async {
    urls.add(url);
    if (error != null) throw error!;
    return bytes;
  }

  @override
  dynamic noSuchMethod(Invocation i) => throw UnimplementedError('${i.memberName}');
}

/// The first bytes of a JPEG (what the fetcher checks) and of a PNG.
List<int> jpeg() => [0xFF, 0xD8, 0xFF, 0xE0, 0, 0x10, 0x4A, 0x46, 0x49, 0x46, 0, 1, 2, 3, ...List.filled(100, 0)];
List<int> png() => [0x89, 0x50, 0x4E, 0x47, 13, 10, 26, 10, 0, 0, 0, 13, ...List.filled(100, 0)];

const _ok = 'https://i.ytimg.com/vi/x/hq.jpg';

void main() {
  late CoverStore store;
  late AppDatabase db;
  var clock = DateTime(2026, 1, 1);
  setUp(() {
    store = CoverStore(Directory(tempDir().path));
    db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
  });

  CoverFetcher fetcher(_Web w) => CoverFetcher(
        covers: store, web: w, coverRows: CoverRowsRepository(db), itunes: ItunesClient(w), now: () => clock);

  Future<String?> Function() album(String? k) => () async => k;

  String thumbOf(String album) => CoverFetcher.thumbKeyOf(album);

  test('a JPEG is saved as a thumbnail under its own key, never under the real cover key of the album', () async {
    final w = _Web(jpeg());
    final got = await fetcher(w).fetchStreamCover(_ok, album('stream|a'));
    expect(got, (key: thumbOf('stream|a'), real: false));
    expect(store.fileFor(got!.key)!.path, endsWith('.jpg'));
    expect(store.fileFor(CoverStore.coverKeyFor('stream|a')), isNull);
  });

  test('a PNG keeps its extension; a WebP (the cover folder knows only jpg and png) and a cut header are refused', () async {
    final w = _Web(png());
    final f = fetcher(w);
    expect(store.fileFor((await f.fetchStreamCover(_ok, album('stream|p')))!.key)!.path, endsWith('.png'));
    for (final bad in [[...'RIFF'.codeUnits, 0, 0, 0, 0, ...'WEBPVP8X'.codeUnits, 10, 0], [0xFF, 0xD8], [0xFF, 0xD8, 0xFF, 0xE0], [0x89, 0x50, 0x4E, 0x47, 13, 10, 26, 10], List.filled(200, 7)]) {
      w.bytes = bad;
      expect(await f.fetchStreamCover(_ok, album('stream|w')), isNull);
    }
    expect(store.fileFor(thumbOf('stream|w')), isNull);
  });

  test('hosts: a suffix of a name is not the host, an empty label is refused', () {
    bool ok(String u) => CoverFetcher.pictureHost(Uri.parse(u));
    expect(ok('https://i1.sndcdn.com/x'), isTrue);
    expect(ok('https://lh3.googleusercontent.com/x'), isTrue);
    for (final bad in ['https://evilsndcdn.com/x', 'https://.sndcdn.com/x', 'https://sndcdn.com/x', 'https://evilytimg.com/x', 'https://x.i.ytimg.com/x', 'https://evilggpht.com/x']) {
      expect(ok(bad), isFalse, reason: bad);
    }
  });

  test('a Google picture is asked for at 544 px', () async {
    final w = _Web(jpeg());
    await fetcher(w).fetchStreamCover('https://lh3.googleusercontent.com/x=w120-h120-l90', album('stream|a'));
    expect(w.urls.single, 'https://lh3.googleusercontent.com/x=w544-h544-l90');
  });

  test('http, another host and a network error: null and no file', () async {
    final w = _Web(jpeg());
    final f = fetcher(w);
    expect(await f.fetchStreamCover('http://i.ytimg.com/y.jpg', album('stream|a')), isNull);
    expect(await f.fetchStreamCover('https://192.168.1.1/y.jpg', album('stream|a')), isNull);
    expect(await f.fetchStreamCover('https://evil.example.com/y.jpg', album('stream|a')), isNull);
    expect(w.urls, isEmpty);
    w.bytes = jpeg();
    w.error = DioException.connectionError(requestOptions: RequestOptions(path: _ok), reason: 'down');
    expect(await f.fetchStreamCover(_ok, album('stream|a')), isNull);
    expect(store.fileFor(thumbOf('stream|a')), isNull);
  });

  test('the row no longer wants a cover: before the download nothing is asked, after it nothing is saved', () async {
    final w = _Web(jpeg());
    expect(await fetcher(w).fetchStreamCover(_ok, album(null)), isNull);
    expect(w.urls, isEmpty);
    var n = 0;
    expect(await fetcher(w).fetchStreamCover(_ok, () async => n++ == 0 ? 'stream|a' : null), isNull);
    expect(w.urls, hasLength(1));
    expect(store.fileFor(thumbOf('stream|a')), isNull);
  });

  test('the album changed during the download: the file is saved under the new album', () async {
    var n = 0;
    final got = await fetcher(_Web(jpeg())).fetchStreamCover(_ok, () async => n++ == 0 ? 'stream|old' : 'stream|new');
    expect(got!.key, thumbOf('stream|new'));
    expect(store.fileFor(thumbOf('stream|old')), isNull);
  });

  test('an album with its real cover is not downloaded: the row gets the real file (hasCover true)', () async {
    await store.saveFromBytes('stream|a', jpeg(), 'image/jpeg');
    final w = _Web(jpeg());
    expect(await fetcher(w).fetchStreamCover(_ok, album('stream|a')), (key: CoverStore.coverKeyFor('stream|a'), real: true));
    expect(w.urls, isEmpty);
  });

  test('an album with its thumbnail is not downloaded again, and never gets a second one', () async {
    final w = _Web(jpeg());
    final f = fetcher(w);
    final first = await f.fetchStreamCover(_ok, album('stream|a'));
    expect(await f.fetchStreamCover(_ok, album('stream|a')), first);
    expect(w.urls, hasLength(1));
  });

  test('the real cover that comes during the download wins over the thumbnail just fetched', () async {
    var n = 0;
    final got = await fetcher(_Web(jpeg())).fetchStreamCover(_ok, () async {
      if (n++ == 1) await store.saveFromBytes('stream|a', png(), 'image/png'); // the enrichment saved it meanwhile
      return 'stream|a';
    });
    expect(got, (key: CoverStore.coverKeyFor('stream|a'), real: true));
    expect(store.fileFor(thumbOf('stream|a')), isNull);
  });

  test('a 429 rests the fetcher for the Deezer cooldown: one line, nothing asked meanwhile', () async {
    final w = _Web(jpeg())..error = const RateLimitedException(429);
    final f = fetcher(w);
    expect(await f.fetchStreamCover(_ok, album('stream|a')), isNull);
    w.error = null;
    expect(await f.fetchStreamCover(_ok, album('stream|b')), isNull);
    expect(w.urls, hasLength(1));
    clock = clock.add(DeezerClient.cooldown + const Duration(seconds: 1));
    expect(await f.fetchStreamCover(_ok, album('stream|b')), isNotNull);
  });
}
