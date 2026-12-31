import 'dart:convert';
import 'dart:io';

import 'package:codecore/core/genres/genre_pick.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/enrich_parts.dart';
import 'package:codecore/data/repositories/genre_pick_repository.dart';
import 'package:codecore/data/repositories/track_identity.dart';
import 'package:codecore/core/tags/tag_reader.dart';
import 'package:codecore/services/library/track_corrections.dart';
import 'package:codecore/services/library/track_editor.dart';
import 'package:codecore/services/online/enrich/track_recognizer.dart';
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
  bool busy = false, broken = false;
  Map<String, Object?> artists = _fixture('musicbrainz/genres_artist_search');

  @override
  Future<Object?> getJson(String url, {Map<String, String>? query, CancelToken? cancel, bool strict = false}) async {
    final path = Uri.parse(url).path;
    paths.add(path);
    queries.add('${query?['query']}');
    if (busy) throw WebUnavailableException(url, 503);
    if (broken) throw WebUnavailableException(url, 500);
    if (path.contains('/recording/')) return _fixture('musicbrainz/genres_recording');
    if (path.endsWith('/artist')) return artists;
    return null;
  }

  @override
  Future<List<int>?> getBytes(String url, {int maxBytes = 0, CancelToken? cancel}) async => null;
}

/// Sure that every song is «Song» by «Band».
class _Sure implements TrackRecognizer {
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);

  @override
  Future<RecogOutcome> recognize(Track t, {required textProbe, cancel}) async => RecogOutcome(
    rec: Recognition(at: 1, src: RecogSource.tags, sure: true, identity: const TrackIdentity(title: 'Song', artist: 'Band')),
    asked: true,
  );
}

class _NoTags implements TagReader {
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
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
  /// [still]: the client's clock stands, so its rest after a 503 lasts.
  EnrichEngine engine({String? key, bool still = false}) {
    var mbNow = now;
    return EnrichEngine(
      db: r.db,
      tracks: r.repo,
      resolver: r.engine.resolver,
      covers: r.engine.covers,
      chain: r.chain,
      language: () => 'it',
      limiter: RateLimiter(minGap: Duration.zero),
      genres: GenreEnricher(
        // Hours pass between two requests: only the database can save one, not the client's cache.
        MusicBrainzClient(web, pause: (_) async {}, now: () => still ? now : mbNow = mbNow.add(const Duration(hours: 7))),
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

  test('a recheck that finds nothing keeps the labels of song, artist and album', () async {
    final id = await r.add(artist: 'Lazza', album: 'Homework');
    final song = GenrePickRepository.trackScope(id);
    await repo.saveLabels(song, GenreSource.musicbrainz, {'trap': 2});
    await repo.saveLabels('al:k', GenreSource.discogs, {'House': 2, '': -1});
    await engine().completeOne(id, genres);
    final before = await labels();
    expect(before.keys, contains(('ar:lazza', GenreSource.musicbrainz)));
    await repo.reaskAll();
    web.artists = {'artists': <Object>[]};
    discogs.answer = (_) => (200, {'results': <Object>[]});
    await engine(key: 'k').completeOne(id, genres);
    expect(await labels(), before);
    for (final (scope, source) in [(song, GenreSource.musicbrainz), ('al:k', GenreSource.discogs)]) {
      expect(await repo.askedDay(scope, source), isNotNull);
    }
    expect(await repo.notFound('ar:lazza', GenreSource.musicbrainz), isFalse);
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
      // MusicBrainz is alive: a resting Discogs does not end the pass (skipped, not limited).
      expect(out[EnrichPart.genres], code == 429 ? PartOutcome.skipped : PartOutcome.failed);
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

  Future<List<int>> albums(int n) async {
    final ids = <int>[];
    for (var i = 0; i < n; i++) {
      final id = await r.add(artist: 'Lazza', album: 'A$i', path: '/$i.mp3');
      await (r.db.update(r.db.tracks)..where((t) => t.id.equals(id))).write(TracksCompanion(albumKey: Value('k$i')));
      ids.add(id);
    }
    return ids;
  }

  Future<EnrichRound> pass(EnrichEngine e) async {
    final completer = EnrichCompleter(engine: e, repo: r.credits, parts: () => genres, waitIdle: () async {});
    await completer.run();
    return completer.genrePass!;
  }

  test('MusicBrainz resting: Discogs goes on for every album, the songs stay due', () async {
    final ids = await albums(7);
    discogs.answer = (_) => (200, {'results': <Object>[]});
    web.busy = true;
    final round = await pass(engine(key: 'k', still: true));
    expect((round.limited, round.noAnswer), (true, false));
    expect(web.paths, hasLength(1), reason: 'nothing asked of a source that rests');
    expect({for (final s in discogs.sent) s.queryParameters['release_title']}, hasLength(7));
    expect(await r.credits.dueGenreIds(const {}), ids);
  });

  test('Discogs resting: MusicBrainz goes on, the songs stay due', () async {
    final ids = await albums(7);
    discogs.answer = (_) => (429, {'message': 'slow down'});
    final round = await pass(engine(key: 'k'));
    expect((round.limited, round.noAnswer), (true, false));
    expect(discogs.sent, hasLength(1));
    for (final id in ids) {
      expect(await repo.askedDay(GenrePickRepository.trackScope(id), GenreSource.musicbrainz), isNotNull);
    }
    expect(await r.credits.dueGenreIds(const {}), ids);
  });

  test('both sources resting: the pass ends', () async {
    await albums(7);
    discogs.answer = (_) => (429, {'message': 'slow down'});
    web.busy = true;
    final round = await pass(engine(key: 'k', still: true));
    expect((round.limited, round.processed), (true, 1));
    expect([web.paths.length, discogs.sent.length], [1, 1]);
  });

  test('the genre pass gives way to waiting work and carries on where it was', () async {
    for (var i = 0; i < 25; i++) {
      await r.add(artist: 'Lazza', path: '/$i.mp3');
    }
    var waiting = false;
    final completer = EnrichCompleter(
      engine: engine(),
      repo: r.credits,
      parts: () => genres,
      waitIdle: () async {},
      yieldPass: () => waiting,
      onGenres: (g) => waiting = waiting || (g?.done ?? 0) > 0,
    );
    await completer.run();
    expect(completer.passInterrupted, isTrue);
    expect(await r.credits.dueGenreIds(const {}, limit: 100), hasLength(5), reason: 'the chunk in hand, no more');
    // Work waiting from the start: the pass takes nothing, so the other work goes first.
    await completer.run();
    expect(await r.credits.dueGenreIds(const {}, limit: 100), hasLength(5));
    final alone = EnrichCompleter(engine: engine(), repo: r.credits, parts: () => genres, waitIdle: () async {});
    await alone.run();
    expect(alone.passInterrupted, isFalse);
    expect(await r.credits.dueGenreIds(const {}), isEmpty);
  });

  test('a song edited by hand: the stored recording id is not used', () async {
    final id = await r.add(artist: 'Lazza', userEdited: true);
    await r.db.into(r.db.trackEnrich).insert(TrackEnrichCompanion.insert(trackId: Value(id), mbid: const Value('833f00e1')));
    await engine().completeOne(id, genres);
    expect(web.paths, ['/ws/2/artist']);
  });

  test('a band with «&» or «,» in its name is searched whole', () async {
    web.artists = {
      'artists': [
        {'id': 'e', 'name': 'Earth, Wind & Fire', 'score': 100, 'tags': [{'name': 'funk', 'count': 3}]},
      ],
    };
    await engine().completeOne(await r.add(artist: 'Earth, Wind & Fire'), genres);
    expect(web.queries, ['artist:"Earth, Wind & Fire"']);
    expect((await labels()).values.single, {'funk'});
  });

  test('a credit of two artists: whole first, then the first name', () async {
    await engine().completeOne(await r.add(artist: 'Lazza, Sfera Ebbasta'), genres);
    expect(web.queries, ['artist:"Lazza, Sfera Ebbasta"', 'artist:"Lazza"']);
    expect((await labels())[('ar:lazza', GenreSource.musicbrainz)], contains('italian rap'));
  });

  Map<String, Object?> artistsTagged(Map<String, String> tags) => {
    'artists': [
      for (final e in tags.entries)
        {'id': e.key, 'name': e.key, 'score': 100, 'tags': [{'name': e.value, 'count': 3}]},
    ],
  };

  Future<String?> genreOf(int id) async => (await repo.pickOf(id))?.genre;

  Future<void> run(List<int> ids) async {
    await repo.refresh();
    for (final id in ids) {
      await engine().completeOne(id, genres);
    }
    await repo.refresh();
  }

  for (final bandFirst in [true, false]) {
    test('«Earth, Wind & Fire» and «Earth» keep their own genres (band first: $bandFirst)', () async {
      web.artists = artistsTagged({'Earth, Wind & Fire': 'funk', 'Earth': 'doom metal'});
      final band = await r.add(artist: 'Earth, Wind & Fire', path: '/1');
      final other = await r.add(artist: 'Earth', path: '/2');
      await run(bandFirst ? [band, other] : [other, band]);
      expect(await genreOf(other), 'metal');
      expect(await genreOf(band), allOf(isNotNull, isNot('metal')));
      expect((await labels())[('ar:earth wind and fire', GenreSource.musicbrainz)], {'funk'});
      expect((await labels())[('ar:earth', GenreSource.musicbrainz)], {'doom metal'});
    });
  }

  test('a full credit found with no genres we know never becomes its first name, now or later', () async {
    web.artists = {
      'artists': [
        {'id': 'e', 'name': 'Earth, Wind & Fire', 'score': 100},
        {'id': 'x', 'name': 'Earth', 'score': 100, 'tags': [{'name': 'doom metal', 'count': 3}]},
      ],
    };
    final first = await r.add(artist: 'Earth, Wind & Fire', path: '/1');
    final later = await r.add(artist: 'Earth, Wind & Fire', path: '/2');
    final other = await r.add(artist: 'Earth', path: '/3');
    await run([other, first, later]);
    expect(web.queries, ['artist:"Earth"', 'artist:"Earth, Wind & Fire"']);
    expect([await genreOf(other), await genreOf(first), await genreOf(later)], ['metal', null, null]);
  });

  test('«Artist feat. Guest» falls back to the artist, also when the artist is already known', () async {
    web.artists = artistsTagged({'Lazza': 'italian rap'});
    final solo = await r.add(artist: 'Lazza', path: '/1');
    final feat = await r.add(artist: 'Lazza feat. Guest', path: '/2');
    final again = await r.add(artist: 'Lazza feat. Guest', path: '/3');
    await run([solo, feat]);
    expect(web.queries, ['artist:"Lazza"', 'artist:"Lazza feat. Guest"']);
    expect([await genreOf(solo), await genreOf(feat), await genreOf(again)], ['hiphop', 'hiphop', 'hiphop']);
  });

  test('«AC/DC»: one search for the whole name, and its labels reach every song of it', () async {
    web.artists = artistsTagged({'AC/DC': 'hard rock', 'AC': 'jazz'});
    final one = await r.add(artist: 'AC/DC', path: '/1');
    final two = await r.add(artist: 'AC/DC', path: '/2');
    await run([one]);
    expect(web.queries, ['artist:"AC/DC"']);
    expect([await genreOf(one), await genreOf(two)], ['rock', 'rock']);
    final ac = await r.add(artist: 'AC', path: '/3');
    await run([ac]);
    expect(await genreOf(ac), 'jazz');
    expect(await genreOf(one), 'rock');
  });

  test('Discogs is asked with the album artist, else the whole credit and then its first name', () async {
    final own = await r.add(artist: 'Guest, Daft Punk', album: 'Random Access Memories', path: '/1');
    await (r.db.update(r.db.tracks)..where((t) => t.id.equals(own))).write(const TracksCompanion(albumArtist: Value('Daft Punk')));
    await engine(key: 'k').completeOne(own, genres);
    expect([for (final s in discogs.sent) s.queryParameters['artist']], ['Daft Punk']);

    discogs.sent.clear();
    await r.db.delete(r.db.genreLabels).go();
    final feat = await r.add(artist: 'Daft Punk feat. Guest', album: 'Random Access Memories', path: '/2');
    await engine(key: 'k').completeOne(feat, genres);
    expect([for (final s in discogs.sent) s.queryParameters['artist']], ['Daft Punk feat. Guest', 'Daft Punk feat. Guest', 'Daft Punk']);
    expect((await labels())[('al:k', GenreSource.discogs)], contains('Disco'));
  });

  test('one Discogs search per album, also before the first answer is written', () async {
    final a = await r.add(artist: 'Daft Punk', album: 'Random Access Memories', path: '/1');
    final b = await r.add(artist: 'Daft Punk', album: 'Random Access Memories', path: '/2');
    final e = engine(key: 'k').genres!;
    final tracks = await r.db.select(r.db.tracks).get();
    final first = await e.gather(tracks.firstWhere((t) => t.id == a));
    final second = await e.gather(tracks.firstWhere((t) => t.id == b));
    expect(discogs.sent, hasLength(1));
    for (final g in [first, second]) {
      expect(g.saves.where((s) => s.source == GenreSource.discogs).single.labels, contains('Disco'));
    }
  });

  test('what iTunes already answers is kept as a label, at no extra request', () async {
    final id = await r.add();
    await r.engine.completeOne(id, {EnrichPart.meta});
    expect((await labels())[('t:$id', GenreSource.itunes)], {'Rock'});
    expect(r.web.count('musicbrainz'), 0);
  });

  test('a corrected song keeps what Apple said', () async {
    late TrackCorrections corrections;
    final rig = EnrichRig(recognizer: _Sure(), onSure: (t, rec) => corrections.apply(t, rec, byUser: false), genres: true);
    addTearDown(rig.dispose);
    corrections = TrackCorrections(rig.db, TrackEditor(rig.db, _NoTags()), rig.credits, fileBlock: (_) async => null);
    final id = await rig.add(title: 'Junk', artist: 'Channel', genre: 'Pop', isrc: null);
    await rig.engine.completeOne(id, {EnrichPart.meta});
    expect((await rig.repo.getById(id))!.title, 'Song');
    final picks = GenrePickRepository(rig.db);
    await picks.refresh();
    expect((await picks.pickOf(id))!.genre, 'rock');
  });

  test('a source failing for one album does not stop the other songs, and waits', () async {
    discogs.answer = (o) => o.queryParameters['release_title'] == 'Broken' ? (500, {}) : (200, {'results': <Object>[]});
    final broken = [for (var i = 0; i < 6; i++) await r.add(artist: 'Daft Punk', album: 'Broken', path: '/b$i')];
    for (var i = 0; i < 8; i++) {
      await r.add(artist: 'Daft Punk', album: 'Fine', genre: 'Rock', path: '/g$i');
    }
    final e = engine(key: 'k');
    await EnrichCompleter(engine: e, repo: r.credits, parts: () => genres, waitIdle: () async {}).run();
    expect(await r.credits.dueGenreIds(const {}), broken);
    expect(discogs.sent.where((s) => s.queryParameters['release_title'] == 'Broken'), hasLength(1), reason: 'not once a song');
    // Later the album is asked again.
    discogs.answer = (_) => (200, {'results': <Object>[]});
    now = now.add(const Duration(hours: 2));
    await EnrichCompleter(engine: e, repo: r.credits, parts: () => genres, waitIdle: () async {}).run();
    expect(await r.credits.dueGenreIds(const {}), isEmpty);
  });

  test('MusicBrainz answering 500 for every artist rests after a few requests', () async {
    web.broken = true;
    for (var i = 0; i < 20; i++) {
      await r.add(artist: 'Artist $i', path: '/$i');
    }
    final completer = EnrichCompleter(engine: engine(), repo: r.credits, parts: () => genres, waitIdle: () async {});
    await completer.run();
    expect(completer.genrePass!.limited, isTrue);
    expect(web.paths, hasLength(3));
    expect(await r.credits.dueGenreIds(const {}, limit: 100), hasLength(20));
  });

  test('the recording\'s release group and artist are saved only under their own names', () async {
    final id = await r.add(artist: 'Somebody Else', album: 'Another Album');
    await r.db.into(r.db.trackEnrich).insert(TrackEnrichCompanion.insert(trackId: Value(id), mbid: const Value('833f00e1')));
    web.artists = {'artists': <Object>[]};
    await engine().completeOne(id, genres);
    final saved = await labels();
    expect(saved.keys.toList(), [('t:$id', GenreSource.musicbrainz)]);
  });
}
