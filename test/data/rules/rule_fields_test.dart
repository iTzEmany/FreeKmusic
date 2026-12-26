import 'dart:async';

import 'package:codecore/data/sort_spec.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/track_repository.dart';
import 'package:codecore/data/rules/rule_ast.dart';
import 'package:codecore/data/rules/rule_country.dart' show usesOfflineFlag;
import 'package:codecore/data/rules/rule_parser.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

// 94.1 (RuleIn) and 94.2 (new fields) on a fixed DB.

const _day = 86400000;

void main() {
  late AppDatabase db;
  late TrackRepository repo;
  final now = DateTime(2026, 10, 16, 12);
  final nowMs = now.millisecondsSinceEpoch;

  Future<void> add(
    int id,
    String title, {
    String? artist,
    String? albumArtist,
    String? genre,
    int? bitrate,
    String? lyrics,
    String? synced,
    int plays = 0,
    int? lastDaysAgo,
  }) => db
      .into(db.tracks)
      .insert(
        TracksCompanion.insert(
          id: Value(id),
          path: '/m/$id.mp3',
          title: title,
          albumKey: 'k$id',
          format: 'mp3',
          sizeBytes: 1,
          mtimeMs: 1,
          addedAt: 1,
          artist: Value(artist),
          albumArtist: Value(albumArtist),
          genre: Value(genre),
          bitrateKbps: Value(bitrate),
          lyricsPlain: Value(lyrics),
          lyricsSynced: Value(synced),
          playCount: Value(plays),
          lastPlayedAt: Value(
            lastDaysAgo == null ? null : nowMs - lastDaysAgo * _day,
          ),
        ),
      );

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    repo = TrackRepository(db);
    await add(
      1,
      'a',
      artist: 'Queen',
      albumArtist: 'Queen',
      genre: 'Rock',
      bitrate: 320,
      lyrics: 'la',
      plays: 3,
      lastDaysAgo: 2,
    );
    await add(
      2,
      'b',
      artist: 'Queens of the Stone Age',
      genre: 'Rock',
      bitrate: 128,
      synced: '[00:01]la',
      plays: 1,
      lastDaysAgo: 40,
    );
    await add(
      3,
      'c',
      artist: 'Édith Piaf, Jr',
      albumArtist: 'Various Artists',
      genre: 'Pop',
      bitrate: 256,
      lyrics: '',
    );
    await add(4, 'd', artist: 'Nina Simone feat. X', genre: 'Jazz');
    await add(5, 'e', artist: 'Daft Punk'); // no genre, no data at all
    // Genres of the 93: track 3 has a second genre.
    for (final (id, pos, g) in [
      (1, 0, 'Rock'),
      (3, 0, 'Pop'),
      (3, 1, 'Soul'),
      (4, 0, 'Jazz'),
    ]) {
      await db
          .into(db.trackGenres)
          .insert(
            TrackGenresCompanion.insert(trackId: id, genre: g, position: pos),
          );
    }
    await db
        .into(db.trackEnrich)
        .insert(
          TrackEnrichCompanion(
            trackId: const Value(1),
            details: const Value('{"bpm": 120.5, "label": "EMI"}'),
          ),
        );
    await db
        .into(db.trackEnrich)
        .insert(
          TrackEnrichCompanion(
            trackId: const Value(2),
            details: const Value('{"bpm": 90, "label": "Interscope"}'),
          ),
        );
    await db
        .into(db.trackEnrich)
        .insert(
          TrackEnrichCompanion(
            trackId: const Value(3),
            details: const Value('not json'),
          ),
        );
    await db
        .into(db.artistCountries)
        .insert(
          ArtistCountriesCompanion.insert(
            artistKey: 'queen',
            country: const Value('GB'),
            checkedAt: 1,
          ),
        );
    await db
        .into(db.artistCountries)
        .insert(
          ArtistCountriesCompanion.insert(
            artistKey: 'edith piaf',
            country: const Value('FR'),
            checkedAt: 1,
          ),
        );
    await db
        .into(db.artistCountries)
        .insert(
          ArtistCountriesCompanion.insert(
            artistKey: 'nina simone',
            country: const Value('US'),
            checkedAt: 1,
          ),
        );
    await db
        .into(db.artistCountries)
        .insert(
          ArtistCountriesCompanion.insert(artistKey: 'daft punk', checkedAt: 1),
        ); // not found
  });
  tearDown(() => db.close());

  Future<Set<int>> run(String rules) async => {
    for (final t
        in await repo.watchByRules(parseRules(rules).expr, now: now).first)
      t.id,
  };

  group('RuleIn', () {
    test(
      'exact, not substring; commas and accents live inside the quotes',
      () async {
        expect(await run('artista:"Queen","Daft Punk"'), {1, 5});
        expect(await run('artista:"Édith Piaf, Jr","Queen"'), {1, 3});
        expect(await run('artista:Queen'), {1, 2}); // still a substring
        expect(await run('artista:"queen","DAFT PUNK"'), {
          1,
          5,
        }); // case ignored
      },
    );

    test('with NOT, and with one value', () async {
      expect(await run('-artista:"Queen","Daft Punk"'), {2, 3, 4});
      expect(await run('artista:"Queen",'), {1});
      expect(await run('genere:"Soul","Jazz"'), {3, 4});
    });

    test('parses and prints canonically', () {
      for (final s in [
        'artista:"A","B"',
        'artista:"A",',
        'artista:"Édith, Piaf","B c"',
        '-genere:"x","y"',
      ]) {
        final e = parseRules(s);
        expect(e.warnings, isEmpty, reason: s);
        expect(formatRules(e.expr), s);
      }
      expect(
        parseRules('artista:"A","B"').expr,
        const RuleIn(RuleField.artist, ['A', 'B']),
      );
      expect(
        parseRules('artista:"pink floyd"').expr,
        const RuleContains(RuleField.artist, 'pink floyd'),
      );
      expect(parseRules('artista:"A",b').expr, isA<RuleContains>());
    });

    test(
      'spaces after the comma of a quoted list are allowed; canonical has none',
      () async {
        final p = parseRules('artista:"Queen", "Daft Punk"');
        expect(p.warnings, isEmpty);
        expect(formatRules(p.expr), 'artista:"Queen","Daft Punk"');
        expect(await run('artista:"Queen", "Daft Punk"'), {1, 5});
        expect(
          formatRules(parseRules('artista:"Queen", preferiti').expr),
          'artista:"Queen", preferiti',
        );
      },
    );

    test('cartella stays a substring, never a list', () {
      expect(parseRules('cartella:"a","b"').expr, isNot(isA<RuleIn>()));
    });

    test('an empty value is reported and skipped', () {
      final p = parseRules('artista:"A",""');
      expect(p.warnings.single.kind, RuleWarningKind.emptyValue);
      expect(formatRules(p.expr), '');
    });
  });

  group('new fields', () {
    test('ultimoascolto counts days back; never played is out', () async {
      expect(await run('ultimoascolto<7g'), {1});
      expect(await run('ultimoascolto>30g'), {
        2,
        3,
        4,
        5,
      }); // never played = long ago
      expect(await run('-ultimoascolto<7g'), {2, 3, 4, 5});
      expect(await run('ultimoascolto:30..'), {2, 3, 4, 5});
      expect(await run('ultimoascolto:0..60d'), {1, 2});
      expect(
        formatRules(parseRules('ultimoascolto>30d').expr),
        'ultimoascolto>30g',
      );
    });

    test(
      'mai-ascoltati',
      () async => expect(await run('mai-ascoltati'), {3, 4, 5}),
    );

    test('artistaalbum', () async {
      expect(await run('artistaalbum:queen'), {1});
      expect(await run('artistaalbum:"Various Artists","Queen"'), {1, 3});
    });

    test(
      'nazionalita uses the main artist key; unknown country is out',
      () async {
        expect(await run('nazionalita:GB'), {
          1,
        }); // not «Queens of the Stone Age»
        expect(await run('nazionalita:fr'), {3});
        expect(await run('nazionalita:"GB","US"'), {1, 4});
        expect(await run('-nazionalita:GB'), {2, 3, 4, 5});
        expect(
          await repo.countByRules(
            parseRules('nazionalita:"GB","FR"').expr,
            now: now,
          ),
          2,
        );
      },
    );

    test(
      'etichetta and bpm come from the enrichment; bad JSON is out',
      () async {
        expect(await run('etichetta:emi'), {1});
        expect(await run('etichetta:"Interscope",'), {2});
        expect(await run('bpm>100'), {1});
        expect(await run('bpm:80..100'), {2});
        expect(await run('bpm:120.5'), {1});
        expect(await run('-bpm>100'), {2, 3, 4, 5});
        expect(await run('bpm:121'), {1}); // equality rounds: 120.5 -> 121
        expect(await run('bpm:90'), {2});
      },
    );

    test('bitrate, con-testo', () async {
      expect(await run('bitrate>=256'), {1, 3});
      expect(await run('bitrate:..200'), {2});
      expect(await run('con-testo'), {1, 2});
      expect(await run('-con-testo'), {3, 4, 5});
    });

    test(
      'genere looks at every genre; old single-column tracks still match',
      () async {
        expect(await run('genere:soul'), {3});
        expect(await run('genere:rock'), {1, 2}); // 2 has no track_genres row
        expect(await run('-genere:pop'), {1, 2, 4, 5});
      },
    );

    test('rules read only the tables they use', () async {
      var n = 0;
      final sub = repo
          .watchByRules(parseRules('artista:queen').expr, now: now)
          .listen((_) => n++);
      await Future<void>.delayed(const Duration(milliseconds: 100));
      final before = n;
      await db
          .into(db.trackEnrich)
          .insert(
            TrackEnrichCompanion(
              trackId: const Value(4),
              details: const Value('{}'),
            ),
          );
      await db
          .into(db.artistCountries)
          .insert(
            ArtistCountriesCompanion.insert(artistKey: 'zz', checkedAt: 1),
          );
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(n, before);
      await sub.cancel();
    });

    // The stream is debounced: wait (up to 3 s) until the last list is [want].
    Future<void> settles(List<Set<int>> lists, Set<int> want) async {
      final end = DateTime.now().add(const Duration(seconds: 3));
      while (DateTime.now().isBefore(end) &&
          !(lists.last.length == want.length && lists.last.containsAll(want))) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
      expect(lists.last, want);
    }

    test(
      'a nazionalita rule follows new countries without reopening',
      () async {
        final lists = <Set<int>>[];
        final sub = repo
            .watchByRules(parseRules('nazionalita:IT').expr, now: now)
            .listen((r) => lists.add({for (final t in r) t.id}));
        await Future<void>.delayed(const Duration(milliseconds: 100));
        expect(lists.last, isEmpty);
        await db
            .into(db.artistCountries)
            .insertOnConflictUpdate(
              ArtistCountriesCompanion.insert(
                artistKey: 'daft punk',
                country: const Value('IT'),
                checkedAt: 1,
              ),
            );
        await settles(lists, {5});
        await add(6, 'f', artist: 'Daft Punk');
        await settles(lists, {5, 6});
        await sub.cancel();
      },
    );

    test('sort and limit are unchanged', () async {
      final r = await repo
          .watchByRules(
            parseRules('bitrate>0').expr,
            sort: SortSpec.personal,
            limit: 2,
            now: now,
          )
          .first;
      expect(r.length, 2);
    });
  });
  group('local flags (178.2)', () {
    // Tracks 1-5 are files here (kind 0). 10 is missing, 11 streamed (saved), 12 streamed
    // and in the Offline area, 13 streamed but not saved (never in the library).
    Future<void> shadow(int id, {bool saved = true, bool missing = false, int kind = 2}) =>
        db.into(db.tracks).insert(TracksCompanion.insert(
          id: Value(id),
          path: kind == 2 ? 'stream:youtube:abcdefghij$id' : '/m/$id.mp3',
          title: 't$id',
          albumKey: 'k$id',
          format: 'mp3',
          sizeBytes: 1,
          mtimeMs: 1,
          addedAt: 1,
          kind: Value(kind),
          saved: Value(saved),
          missing: Value(missing),
        ));

    setUp(() async {
      await shadow(10, kind: 0, missing: true);
      await shadow(11);
      await shadow(12);
      await shadow(13, saved: false);
      for (final id in [12, 13]) {
        await db.into(db.offlineFiles).insert(OfflineFilesCompanion.insert(
          streamKey: 'youtube:abcdefghij$id',
          fileName: 'f$id',
          bytes: 1,
          source: 0,
          addedAt: 1,
        ));
      }
    });

    test('each flag gives the right tracks', () async {
      expect(await run('scaricato-qui'), {1, 2, 3, 4, 5});
      expect(await run('solo-streaming'), {11});
      expect(await run('in-offline'), {12});
      expect(await run('-solo-streaming -in-offline'), {1, 2, 3, 4, 5});
      expect(await run('downloaded-here'), await run('scaricato-qui'));
      expect(await run('stream-only'), {11});
      expect(await run('offline-copy'), {12});
    });

    test('rules saved before read the same: a bare «offline» is still text', () async {
      expect(parseRules('offline').expr, const RuleText('offline'));
      expect(parseRules('scaricato').expr, const RuleText('scaricato'));
      for (final r in [
        'preferiti', 'mai-ascoltati', 'con-testo', 'artista:queen -con-testo',
        'bitrate>=256 OR preferiti', 'floyd', 'ascolti>0',
      ]) {
        expect(parseRules(parseRules(r).expr.canonical).expr, parseRules(r).expr, reason: r);
      }
      expect(parseRules('artista:queen preferiti').expr.canonical, 'artista:queen preferiti');
      expect(await run('con-testo'), {1, 2});
    });

    test('the list follows a change in offline_files', () async {
      final it = StreamIterator(repo.watchByRules(parseRules('in-offline').expr, now: now).map((l) => l.length));
      addTearDown(it.cancel);
      expect(await it.moveNext(), isTrue);
      expect(it.current, 1);
      await (db.delete(db.offlineFiles)..where((t) => t.streamKey.equals('youtube:abcdefghij12'))).go();
      expect(await it.moveNext(), isTrue);
      expect(it.current, 0);
    });
  });

  group('«su» a device of mine (178.4)', () {
    Future<void> inventory(String id, Iterable<int> tracks) async {
      await db.into(db.deviceInventories).insert(
        DeviceInventoriesCompanion.insert(deviceId: id, name: 'B', updatedAt: 1, total: tracks.length),
      );
      for (final t in tracks) {
        await db.into(db.deviceTracks).insert(DeviceTracksCompanion.insert(deviceId: id, trackId: t));
      }
    }

    test('the canonical text round-trips, quoting ids with special characters', () {
      for (final id in ['b', 'a b', 'id:1']) {
        final e = RuleContains(RuleField.device, id);
        expect(parseRules(e.canonical).expr, e, reason: id);
        expect(parseRules(RuleNot(e).canonical).expr, RuleNot(e), reason: id);
      }
      expect(const RuleContains(RuleField.device, 'b').canonical, 'su:b');
      expect(parseRules('-su:b').expr, const RuleNot(RuleContains(RuleField.device, 'b')));
    });

    test('the other tracks are «-su:B»; a never-synced or unknown device gives none', () async {
      await inventory('b', [1, 4]);
      expect(await run('su:b'), {1, 4});
      expect(await run('-su:b'), {2, 3, 5});
      expect(await run('su:b OR artista:queen'), {1, 2, 4});
      for (final r in ['su:nope', '-su:nope', 'su:"x y"', '-su:"x y"']) {
        expect(await run(r), isEmpty, reason: r);
      }
    });

    test('the list follows a new inventory', () async {
      final it = StreamIterator(repo.watchByRules(parseRules('-su:b').expr, now: now).map((l) => l.length));
      addTearDown(it.cancel);
      expect(await it.moveNext(), isTrue);
      expect(it.current, 0, reason: 'never synced');
      await inventory('b', [1, 2]);
      while (await it.moveNext()) {
        if (it.current == 3) break;
      }
      expect(it.current, 3);
    });
    test('a list of devices is an OR over all of them; an unsynced one is unknown (NULL), never false', () async {
      await inventory('b', [1, 4]);
      await inventory('c', [2]);
      expect(await run('su:"b","c"'), {1, 2, 4});
      expect(await run('-su:"b","c"'), {3, 5});
      expect(await run('su:"b","nope"'), {1, 4}, reason: 'true OR unknown is true, the rest unknown');
      expect(await run('-su:"b","nope"'), isEmpty, reason: 'NOT unknown is unknown: no rows');
    });

    test('the first inventory of a device, even an empty one, refreshes «-su:b»', () async {
      final it = StreamIterator(repo.watchByRules(parseRules('-su:b').expr, now: now).map((l) => l.length));
      addTearDown(it.cancel);
      expect(await it.moveNext(), isTrue);
      expect(it.current, 0, reason: 'never synced');
      await db.into(db.deviceInventories).insert(
        DeviceInventoriesCompanion.insert(deviceId: 'b', name: 'B', updatedAt: 1, total: 0),
      );
      expect(await it.moveNext(), isTrue);
      expect(it.current, 5, reason: 'synced and empty: every track is missing there');
    });

    test('a rule saved before as «su:xyz» (free text) is now the device filter (D-796)', () {
      expect(parseRules('su:xyz').expr, const RuleContains(RuleField.device, 'xyz'));
    });
  });

  group('flag words', () {
    test('usesOfflineFlag sees solo-streaming and in-offline anywhere in the tree', () {
      for (final r in ['solo-streaming', 'in-offline', '-in-offline', 'preferiti OR in-offline', 'preferiti solo-streaming', 'preferiti -in-offline']) {
        expect(usesOfflineFlag(parseRules(r).expr), isTrue, reason: r);
      }
      for (final r in ['preferiti', 'scaricato-qui', 'artista:queen -preferiti', 'preferiti OR con-testo']) {
        expect(usesOfflineFlag(parseRules(r).expr), isFalse, reason: r);
      }
    });

    test('a quoted flag word stays a text through a save and a reload', () {
      for (final w in ['in-offline', 'scaricato-qui', 'solo-streaming', 'preferiti', 'OFFLINE-COPY']) {
        final e = parseRules('"$w"').expr;
        expect(e, RuleText(w), reason: w);
        expect(parseRules(e.canonical).expr, e, reason: w);
      }
    });
  });
}
