import 'dart:convert';
import 'dart:io';

import 'package:codecore/core/genres/genre_pick.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/enrich_parts.dart';
import 'package:codecore/data/repositories/genre_pick_repository.dart';
import 'package:codecore/services/online/catalog/musicbrainz_client.dart';
import 'package:codecore/services/online/enrich/enrich_completer.dart';
import 'package:codecore/services/online/enrich/enrich_engine.dart';
import 'package:codecore/services/online/enrich/genre_enricher.dart';
import 'package:codecore/services/online/net/http_client.dart';
import 'package:dio/dio.dart' show CancelToken;
import 'package:drift/drift.dart' show Value;
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/enrich_fakes.dart';
import '../../../support/fake_discogs.dart';

Map<String, Object?> _fixture(String path) => jsonDecode(File('test/fixtures/$path.json').readAsStringSync()) as Map<String, Object?>;

/// MusicBrainz only: the recorded recording lookup and artist search.
class _Mb implements WebClient {
  final paths = <String>[];
  final queries = <String>[];
  bool busy = false;
  Map<String, Object?> artists = _fixture('musicbrainz/genres_artist_search');

  @override
  Future<Object?> getJson(String url, {Map<String, String>? query, CancelToken? cancel, bool strict = false}) async {
    final path = Uri.parse(url).path;
    paths.add(path);
    queries.add('${query?['query']}');
    if (busy) throw WebUnavailableException(url, 503);
    if (path.contains('/recording/')) return _fixture('musicbrainz/genres_recording');
    if (path.endsWith('/artist')) return artists;
    return null;
  }

  @override
  Future<List<int>?> getBytes(String url, {int maxBytes = 0, CancelToken? cancel}) async => null;
}

void main() {
  late EnrichRig r;
  late _Mb web;
  late FakeDiscogsAdapter discogs;
  late GenrePickRepository repo;
  var now = DateTime(2026, 6, 1);
  const genres = {EnrichPart.genres};

  setUp(() {
    r = EnrichRig();
    web = _Mb();
    discogs = FakeDiscogsAdapter((o) => (200, o.queryParameters['type'] == 'master' ? _fixture('discogs/search_master') : {'results': <Object>[]}));
    repo = GenrePickRepository(r.db);
    now = DateTime(2026, 6, 1);
  });
  tearDown(() => r.dispose());

  /// An engine whose only source is the genre part; [key] null = no Discogs key.
  EnrichEngine engine({String? key}) {
    var mbNow = now;
    return EnrichEngine(
      db: r.db,
      tracks: r.repo,
      resolver: r.engine.resolver,
      covers: r.engine.covers,
      chain: r.chain,
      language: () => 'it',
      genres: GenreEnricher(
        // Hours pass between two requests: only the database can save one, not the client's cache.
        MusicBrainzClient(web, pause: (_) async {}, now: () => mbNow = mbNow.add(const Duration(hours: 7))),
        fakeDiscogs(discogs, token: key).$1,
        repo,
        nowMs: () => now.millisecondsSinceEpoch,
      ),
    );
  }

  Future<Map<(String, GenreSource), Set<String>>> labels() async {
    final out = <(String, GenreSource), Set<String>>{};
    for (final l in await r.db.select(r.db.genreLabels).get()) {
      if (l.label.isEmpty) continue;
      (out[(l.scopeKey, GenreSource.values[l.source])] ??= {}).add(l.label);
    }
    return out;
  }

  test('an artist with 100 songs: one artist request, and its labels reach them all', () async {
    final ids = [for (var i = 0; i < 100; i++) await r.add(artist: 'Lazza', path: '/$i.mp3')];
    final e = engine();
    for (final id in ids) {
      await e.completeOne(id, genres);
    }
    expect(web.paths, ['/ws/2/artist']);
    expect((await labels())[('ar:lazza', GenreSource.musicbrainz)], containsAll(['hip hop', 'trap music', 'italian rap']));
    await repo.refresh();
    expect((await repo.pickOf(ids.last))!.genre, 'hiphop');
    expect(discogs.sent, isEmpty, reason: 'no key, no request');
  });

  test('a known recording id: one request gives recording and artist; no search', () async {
    final id = await r.add(artist: 'Daft Punk', album: 'Random Access Memories');
    await r.db.into(r.db.trackEnrich).insert(TrackEnrichCompanion.insert(trackId: Value(id), mbid: const Value('833f00e1')));
    final out = await engine().completeOne(id, genres);
    expect(out[EnrichPart.genres], PartOutcome.found);
    expect(web.paths, ['/ws/2/recording/833f00e1']);
    final saved = await labels();
    expect(saved[('t:$id', GenreSource.musicbrainz)], containsAll(['disco', 'electronic', 'synth-pop']));
    expect(saved[('t:$id', GenreSource.musicbrainz)], isNot(contains('happy')), reason: 'a tag that is no genre');
    expect(saved[('ar:daft punk', GenreSource.musicbrainz)], contains('electronic'));
  });

  test('homonym artists give nothing', () async {
    web.artists = {
      'artists': [
        for (final tag in ['rock', 'jazz'])
          {'id': tag, 'name': 'Nirvana', 'score': 95, 'tags': [{'name': tag, 'count': 3}]},
      ],
    };
    final id = await r.add(artist: 'Nirvana');
    final out = await engine().completeOne(id, genres);
    expect(out[EnrichPart.genres], PartOutcome.none);
    expect(await labels(), isEmpty);
  });

  test('a 503 does not mark the song done; the next run asks again', () async {
    final id = await r.add(artist: 'Lazza');
    web.busy = true;
    expect((await engine().completeOne(id, genres))[EnrichPart.genres], PartOutcome.limited);
    expect(await r.credits.dueGenreIds(const {}), [id]);
    web.busy = false;
    expect((await engine().completeOne(id, genres))[EnrichPart.genres], PartOutcome.found);
    expect(await r.credits.dueGenreIds(const {}), isEmpty);
    final asked = web.paths.length;
    expect((await engine().completeOne(id, genres))[EnrichPart.genres], PartOutcome.skipped);
    expect(web.paths, hasLength(asked), reason: 'done: asked nothing');
  });

  test('the artist is asked again after months, not before', () async {
    await engine().completeOne(await r.add(artist: 'Lazza', path: '/1'), genres);
    now = now.add(const Duration(days: 179));
    await engine().completeOne(await r.add(artist: 'Lazza', path: '/2'), genres);
    expect(web.paths, hasLength(1));
    now = now.add(const Duration(days: 2));
    await engine().completeOne(await r.add(artist: 'Lazza', path: '/3'), genres);
    expect(web.paths, hasLength(2));
  });

  test('with the key: the sure master of the album, once per album', () async {
    final a = await r.add(artist: 'Daft Punk', album: 'Random Access Memories', path: '/1');
    final b = await r.add(artist: 'Daft Punk', album: 'Random Access Memories', path: '/2');
    final e = engine(key: 'SecretToken123');
    await e.completeOne(a, genres);
    await e.completeOne(b, genres);
    expect(discogs.paths, ['/database/search']);
    expect(discogs.sent.single.headers['Authorization'], 'Discogs token=SecretToken123');
    expect(discogs.sent.single.uri.toString(), isNot(contains('SecretToken123')));
    expect((await labels())[('al:k', GenreSource.discogs)], {'Electronic', 'Pop', 'Disco', 'Synth-pop'});
  });

  test('no master: one more request for a release, and nothing when neither is that album', () async {
    final id = await r.add(artist: 'Daft Punk', album: 'Alive 1997');
    await engine(key: 'k').completeOne(id, genres);
    expect([for (final s in discogs.sent) s.queryParameters['type']], ['master', 'release']);
    expect((await labels()).keys.where((k) => k.$2 == GenreSource.discogs), isEmpty);
    expect(await r.credits.dueGenreIds(const {}), isEmpty, reason: 'asked: not again');
  });

  for (final code in [401, 429]) {
    test('Discogs $code: the song is not done', () async {
      discogs.answer = (_) => (code, {'message': 'no'});
      final id = await r.add(artist: 'Daft Punk', album: 'Homework');
      final e = engine(key: 'SecretToken123');
      final out = await e.completeOne(id, genres);
      expect(out[EnrichPart.genres], code == 429 ? PartOutcome.limited : PartOutcome.failed);
      expect(await r.credits.dueGenreIds(const {}), [id]);
      if (code == 401) {
        // The key is refused: nothing more is asked of Discogs, and the song is finished without it.
        await e.completeOne(id, genres);
        expect(discogs.sent, hasLength(1));
        expect(await r.credits.dueGenreIds(const {}), isEmpty);
      }
    });
  }

  test('the key never reaches the log', () async {
    final lines = <String>[];
    final old = debugPrint;
    debugPrint = (m, {wrapWidth}) => lines.add('$m');
    addTearDown(() => debugPrint = old);
    for (final code in [401, 429, 500]) {
      discogs.answer = (_) => (code, {'message': 'SecretToken123'});
      final id = await r.add(artist: 'Daft Punk', album: 'Homework $code', path: '/$code');
      await engine(key: 'SecretToken123').completeOne(id, genres);
    }
    debugPrint = old;
    expect(lines, isNotEmpty);
    expect(lines.where((l) => l.contains('SecretToken123')), isEmpty);
  });

  test('a new key: the done songs are asked again, of Discogs only', () async {
    final id = await r.add(artist: 'Daft Punk', album: 'Random Access Memories');
    await engine().completeOne(id, genres);
    final mb = web.paths.length;
    await repo.reaskSongs();
    await engine(key: 'k').completeOne(id, genres);
    expect(web.paths, hasLength(mb));
    expect(discogs.sent, hasLength(1));
  });

  test('songs with no genre or a bare «Pop» come first', () async {
    final rock = await r.add(genre: 'Rock', path: '/1');
    final pop = await r.add(genre: ' POP ', path: '/2');
    final none = await r.add(path: '/3');
    expect(await r.credits.dueGenreIds(const {}), [pop, none, rock]);
    expect(await r.credits.dueGenreIds({pop}), [none, rock]);
  });

  test('the genre pass of the completer: vaguest first, progress, then null; a resting source is reported', () async {
    final rock = await r.add(genre: 'Rock', artist: 'Lazza', path: '/1');
    await r.add(genre: 'Pop', artist: 'Lazza', path: '/2');
    final progress = <({int done, int total})?>[];
    final completer = EnrichCompleter(
      engine: engine(),
      repo: r.credits,
      parts: () => genres,
      waitIdle: () async {},
      onGenres: progress.add,
    );
    web.busy = true;
    await completer.run();
    expect(completer.genrePass!.limited, isTrue);
    expect(progress.last, isNull);
    web.busy = false;
    progress.clear();
    await completer.run();
    expect(progress.first, (done: 0, total: 2));
    expect(progress[progress.length - 2], (done: 2, total: 2));
    expect(progress.last, isNull);
    expect(await r.credits.dueGenreIds(const {}), isEmpty);
    expect(rock, isPositive);
  });

  test('what iTunes already answers is kept as a label, at no extra request', () async {
    final id = await r.add();
    await r.engine.completeOne(id, {EnrichPart.meta});
    expect((await labels())[('t:$id', GenreSource.itunes)], {'Rock'});
    expect(r.web.count('musicbrainz'), 0);
  });
}
