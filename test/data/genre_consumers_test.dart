// Phase 273.7: every user of a song's genre, with a song «Pop» in the file and «Indie pop» from the online labels.
@Timeout(Duration(minutes: 3)) // the backup tests spawn isolates
library;

import 'dart:io';
import 'dart:math';

import 'package:codecore/core/daylist/mood_table.dart';
import 'package:codecore/core/genres/genre_pick.dart';
import 'package:codecore/core/genres/genre_table.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/filter_counts_repository.dart';
import 'package:codecore/data/repositories/genre_pick_repository.dart';
import 'package:codecore/data/repositories/library_queries.dart';
import 'package:codecore/data/repositories/smart_search.dart';
import 'package:codecore/data/repositories/track_repository.dart';
import 'package:codecore/data/settings/settings_store.dart';
import 'package:codecore/providers/database_providers.dart';
import 'package:codecore/providers/genre_list_providers.dart';
import 'package:codecore/providers/settings_store_provider.dart';
import 'package:codecore/data/rules/rule_parser.dart';
import 'package:codecore/l10n/genre_names.dart';
import 'package:codecore/l10n/l10n_for.dart';
import 'package:codecore/services/backup/backup_service.dart';
import 'package:codecore/services/backup/restore_service.dart';
import 'package:codecore/services/daylist/daylist_taste.dart';
import 'package:codecore/services/library/track_editor.dart';
import 'package:codecore/services/shuffle_plus/seed_resolver.dart';
import 'package:codecore/core/tags/tag_reader.dart';
import 'package:drift/drift.dart' show TableUpdate, Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

import '../support/temp_dir.dart';

class _Tags implements TagReader {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Broken extends GenrePickRepository {
  _Broken(super.db);

  @override
  Stream<Map<int, ShownGenre>> watchShownGenres() => Stream.error(StateError('broken'));
}

/// «a»: Pop in the file, Indie pop online. «b»: Jazz. Both in the music folder [root].
Future<void> _fill(AppDatabase db, {String root = '/music'}) async {
  final folder = await db.into(db.folders).insert(FoldersCompanion.insert(path: root, addedAt: 1));
  for (final (n, genre) in [('a', 'Pop'), ('b', 'Jazz')]) {
    await db.into(db.tracks).insert(TracksCompanion.insert(
        path: '$root/$n.mp3', title: n, albumKey: 'k$n', format: 'mp3', sizeBytes: 1, mtimeMs: 1, addedAt: 1,
        artist: Value('Art $n'), genre: Value(genre), folderId: Value(folder), durationMs: const Value(60000)));
  }
}

Future<void> _compute(AppDatabase db) async {
  final picks = GenrePickRepository(db);
  await picks.saveLabels('t:1', GenreSource.musicbrainz, {'Indie pop': 3});
  await picks.refresh();
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;
  late GenrePickRepository picks;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    picks = GenrePickRepository(db);
    await _fill(db);
    await _compute(db);
  });
  tearDown(() => db.close());

  Future<List<String>> found(String rule) async =>
      [for (final r in await TrackRepository(db).previewByRules(parseRules(rule).expr)) r.track.title]..sort();

  test('a saved rule finds what it found before and the computed genre or style, renamed or merged', () async {
    expect((await picks.pickOf(1))?.style, 'pop.indie');
    expect(await found('genere:"Pop"'), ['a']);
    expect(await found('genere:"Indie pop"'), ['a']);
    expect(await found('genere:indie'), ['a']);
    expect(await found('-genere:"Indie pop"'), ['b']);
    expect(await TrackRepository(db).countByRules(parseRules('genere:"Indie pop"').expr), 1);
    await picks.rename('pop.indie', 'Mio indie');
    expect(await found('genere:"mio indie"'), ['a']);
    expect(await found('genere:Mio'), ['a']);
    await picks.merge('pop.indie', 'rock.grunge');
    expect(await found('genere:Grunge'), ['a']);
    expect(await found('genere:Rock'), ['a']);
    expect(await found('genere:"Indie pop"'), ['a']);
    expect(await found('-genere:Grunge'), ['b']);
  });

  test('a rule matches the name in any language and the user\'s own style', () async {
    await picks.setManual([2], 'cantautori');
    for (final code in ['it', 'en', 'de']) {
      expect(await found('genere:"${genreLabelOf(l10nFor(code), 'cantautori')}"'), ['b'], reason: code);
    }
    await picks.setManual([2], 'pop', customStyleId('pop', 'Da viaggio'));
    expect(await found('genere:"Da viaggio"'), ['b']);
    expect(await found('genere:viaggio'), ['b']);
  });

  test('the editor offers genres and styles beside the raw text', () async {
    final l = l10nFor('it');
    final list = await FilterCountsRepository(db)
        .load(FilterList.genres, genreName: (id, renamed) => genreLabelOf(l, id, renamed));
    expect({for (final e in list) e.value.value: e.value.count}, {'Pop': 1, 'Jazz': 1, 'Indie pop': 1});
  });

  test('the count beside every value is what its rule finds, in any language and spelling', () async {
    for (final (n, genre) in [('c', 'Electronic'), ('d', 'Hip-Hop'), ('e', 'Ambient'), ('f', 'Trap')]) {
      await db.into(db.tracks).insert(TracksCompanion.insert(
          path: '/music/$n.mp3', title: n, albumKey: 'k$n', format: 'mp3', sizeBytes: 1, mtimeMs: 1, addedAt: 1,
          genre: Value(genre)));
    }
    await picks.refresh();
    await picks.setManual([5], 'electronic');
    await picks.setManual([6], 'hiphop', customStyleId('hiphop', 'Da viaggio'));
    final l = l10nFor('it');
    final list = await FilterCountsRepository(db)
        .load(FilterList.genres, genreName: (id, renamed) => genreLabelOf(l, id, renamed));
    final counts = {for (final e in list) e.value.value: e.value.count};
    expect(counts.keys, contains(genreLabelOf(l, 'electronic')));
    // Raw spellings of a listed genre are not offered; a saved rule with one still finds its songs.
    expect(counts.keys, isNot(anyOf(contains('Electronic'), contains('Hip-Hop'))));
    for (final raw in ['Electronic', 'Hip-Hop']) {
      expect(await TrackRepository(db).countByRules(parseRules('genere:"$raw"').expr), isPositive, reason: raw);
    }
    for (final v in counts.entries) {
      expect(await TrackRepository(db).countByRules(parseRules('genere:"${v.key}"').expr), v.value, reason: v.key);
    }
  });

  test('the editor does not offer raw spellings of a genre or style already listed', () async {
    final l = l10nFor('it');
    await db.customStatement("UPDATE tracks SET genre = 'Hip-Hop' WHERE id = 1");
    await db.customStatement("UPDATE tracks SET genre = 'Rap' WHERE id = 2");
    await db.customStatement("DELETE FROM genre_labels");
    await picks.refresh();
    Future<List<String>> values() async => [
      for (final v in await FilterCountsRepository(db)
          .load(FilterList.genres, genreName: (id, renamed) => genreLabelOf(l, id, renamed)))
        v.value.value,
    ]..sort();
    expect(await values(), ['Hip hop']);
    // Unlisted genres stay offered as written.
    await db.customStatement("UPDATE genre_picks SET shown_genre = NULL, shown_style = NULL, genre = NULL, style = NULL WHERE track_id = 2");
    await db.customStatement("UPDATE tracks SET genre = 'Zeuhl' WHERE id = 1");
    expect(await values(), contains('Zeuhl'));
  });

  test('search: the computed names from the start of a word, the tag anywhere as before', () async {
    final tracks = await db.select(db.tracks).get();
    final index = SearchIndex(tracks, {1: ['Pop', 'Indie pop'], 2: ['K-pop']});
    List<String> search(String text) => [for (final t in smartSearch(index, text, nowMs: 0)) t.title]..sort();
    expect(search('indie'), ['a']);
    expect(search('pop'), ['a']);
    expect(search('jazz'), ['b']);
    expect(smartSearch(SearchIndex(tracks), 'indie', nowMs: 0), isEmpty);
  });

  test('the album header and the song details get the genre and style by name', () async {
    SharedPreferences.setMockInitialValues({'language': 'it'});
    final c = ProviderContainer(overrides: [
      databaseProvider.overrideWithValue(db),
      settingsStoreProvider.overrideWithValue(SettingsStore(await SharedPreferences.getInstance())),
    ]);
    addTearDown(c.dispose);
    c.listen(genreNamesByTrackProvider, (_, _) {});
    expect((await c.read(genreNamesByTrackProvider.future))[1], ['Pop', 'Indie pop']);
  });

  test('daylist: style first, then genre; the tags and the user\'s table still count', () async {
    final pick = (await picks.shownGenres())[1]!;
    final table = MoodTable.defaults();
    final taste = tasteOf(['pop'], pick, table);
    expect(taste.genres, containsAll(['pop', 'indie pop']));
    // «Indie pop» has no row of its own: the genre's moods.
    expect(taste.moods, table.moodsOf('pop'));
    final own = table.withMoods('indie pop', {Mood.focus});
    expect(tasteOf(['pop'], pick, own).moods, {Mood.focus});
    const trap = (genre: 'hiphop', style: 'hiphop.trap', genreName: null, styleName: null);
    // The computed moods are added to the tags' ones.
    expect(tasteOf(['pop'], trap, table).moods, {...table.moodsOf('pop'), ...table.moodsOf('hip hop')});
    expect(tasteOf(['pop'], null, table).moods, isNull);
  });

  test('daylist: the user\'s entry wins on any name, and computed moods never take the tags\' ones away', () {
    final table = MoodTable.defaults();
    const rap = (genre: 'hiphop', style: null, genreName: null, styleName: null);
    expect(tasteOf(['rap'], rap, table.withMoods('rap', {Mood.calm})).moods, {Mood.calm});
    const rock = (genre: 'rock', style: null, genreName: null, styleName: null);
    expect(tasteOf(['rock', 'ambient'], rock, table).moods, {...table.moodsOf('rock'), ...table.moodsOf('ambient')});
  });

  test('a failing query leaves the search without genre names, not broken', () async {
    SharedPreferences.setMockInitialValues({'language': 'it'});
    final c = ProviderContainer(overrides: [
      databaseProvider.overrideWithValue(db),
      genrePickRepositoryProvider.overrideWithValue(_Broken(db)),
      settingsStoreProvider.overrideWithValue(SettingsStore(await SharedPreferences.getInstance())),
    ]);
    addTearDown(c.dispose);
    c.listen(genreNamesByTrackProvider, (_, _) {});
    expect(await c.read(genreNamesByTrackProvider.future), isEmpty);
  });

  test('the names are sent again only when one of them changes', () async {
    final seen = <Map<int, ShownGenre>>[];
    final sub = picks.watchShownGenres().listen(seen.add);
    addTearDown(sub.cancel);
    await pumpEventQueue();
    db.notifyUpdates({TableUpdate.onTable(db.genrePicks)}); // a write of the genre pass that changes no name
    await pumpEventQueue();
    expect(seen, hasLength(1));
    await picks.setManual([2], 'blues');
    await pumpEventQueue();
    expect(seen.map((m) => m[2]?.genre), ['jazz', 'blues']);
  });

  test('Casuale+ seeds: the style first, then the genre', () async {
    final shown = await picks.shownGenres();
    final tracks = await db.select(db.tracks).get();
    final more = [...tracks, tracks.first.copyWith(id: 3)];
    final genres = {...shown, 3: (genre: 'pop', style: null, genreName: null, styleName: null)};
    // One third of the songs has the style, two thirds the genre.
    expect(chooseSeeds(more, genres: {...genres, 2: shown[1]!}, random: Random(1)).map((t) => t.id), unorderedEquals([1, 2]));
    expect(chooseSeeds(more, genres: {1: genres[3]!, 3: genres[3]!}, random: Random(1)).map((t) => t.id), unorderedEquals([1, 3]));
  });

  test('the Jam counts and draws by the computed style', () async {
    final q = LibraryQueries(db);
    expect(await q.genreCounts([1, 2]), {'pop.indie': 1, 'jazz': 1});
    expect((await q.randomTracks(genre: 'pop.indie')).map((t) => t.title), ['a']);
  });

  test('a hand edit of title or artist forgets what was asked online; the hand choice stays', () async {
    await db.into(db.genreLabels).insert(GenreLabelsCompanion.insert(scopeKey: 't:1', source: 0, label: '', weight: -1));
    await picks.setManual([2], 'blues');
    final editor = TrackEditor(db, _Tags());
    for (final t in await db.select(db.tracks).get()) {
      await editor.save(t, TrackEdit(title: '${t.title}2', artist: t.artist, album: t.album, genre: t.genre));
    }
    expect((await db.select(db.genreLabels).get()).where((l) => l.scopeKey.startsWith('t:')), isEmpty);
    await picks.refresh();
    expect((await picks.pickOf(2))?.genre, 'blues');
  });

  group('backup', () {
    late Directory dir;
    late File zip;

    setUp(() async {
      dir = tempDir();
      await picks.setManual([2], 'pop', customStyleId('pop', 'Da viaggio'));
      await picks.rename('pop', 'Canzoni');
      await picks.merge('pop.indie', 'pop.itpop');
      SharedPreferences.setMockInitialValues({});
      zip = File(p.join(dir.path, 'b.zip'));
      await BackupService(
        db: db, prefs: await SharedPreferences.getInstance(), coversDir: Directory(p.join(dir.path, 'none')),
        downloadsFile: File(p.join(dir.path, 'none.json')), deviceId: 'A',
      ).createBackup(zip.path);
    });

    Future<Map<String, (String?, String?)>> rules(AppDatabase d) async =>
        {for (final r in await d.select(d.genreRules).get()) r.id: (r.name, r.mergedInto)};

    test('«Sostituisci» gives back picks, renames, merges and own styles', () async {
      final staging = Directory(p.join(dir.path, 'restore'));
      await stageFullRestore(zip, staging);
      final dbFile = File(p.join(dir.path, 'codecore.sqlite'));
      expect(
          await applyPendingRestore(
              dbFile: dbFile, staging: staging, prefs: await SharedPreferences.getInstance(),
              coversDir: Directory(p.join(dir.path, 'c')), schemaVersion: kSchemaVersion),
          isTrue);
      final restored = AppDatabase(NativeDatabase(dbFile));
      addTearDown(restored.close);
      expect((await GenrePickRepository(restored).pickOf(2))?.style, customStyleId('pop', 'Da viaggio'));
      expect(await rules(restored), await rules(db));
    });

    Future<AppDatabase> other() async {
      final here = AppDatabase(NativeDatabase.memory());
      addTearDown(here.close);
      await _fill(here, root: '/other');
      await _compute(here);
      return here;
    }

    test('«Unisci» does not replace a genre typed by hand on the song', () async {
      final here = await other();
      await (here.update(here.tracks)..where((t) => t.id.equals(2))).write(const TracksCompanion(userEdited: Value(true)));
      await GenrePickRepository(here).refresh();
      await mergeBackup(zip, here, Directory(p.join(dir.path, 'c')));
      final b = await GenrePickRepository(here).pickOf(2);
      expect((b?.genre, b?.byHand), ('jazz', false));
    });

    test('«Unisci» brings the pick of a song whose genre was also edited in the backup', () async {
      await (db.update(db.tracks)..where((t) => t.id.equals(2))).write(const TracksCompanion(userEdited: Value(true)));
      final edited = p.join(dir.path, 'edited.zip');
      await BackupService(
        db: db, prefs: await SharedPreferences.getInstance(), coversDir: Directory(p.join(dir.path, 'none')),
        downloadsFile: File(p.join(dir.path, 'none.json')), deviceId: 'A',
      ).createBackup(edited);
      final here = await other();
      await mergeBackup(File(edited), here, Directory(p.join(dir.path, 'c')));
      expect((await GenrePickRepository(here).pickOf(2))?.style, customStyleId('pop', 'Da viaggio'));
    });

    test('«Unisci»: an automatic pick stays automatic, and local renames and merges are kept', () async {
      final here = AppDatabase(NativeDatabase.memory());
      addTearDown(here.close);
      await _fill(here, root: '/other');
      await _compute(here);
      final local = GenrePickRepository(here);
      await local.rename('pop', 'Mie canzoni');
      await local.merge('pop.indie', 'pop.kpop');
      await mergeBackup(zip, here, Directory(p.join(dir.path, 'c')));
      expect((await local.pickOf(1))!.byHand, isFalse);
      expect(await rules(here), {'pop': ('Mie canzoni', null), 'pop.indie': (null, 'pop.kpop')});
    });

    test('«Unisci» skips genres this app does not have', () async {
      await picks.setManual([1], 'xyz', 'xyz.abc');
      await picks.rename('xyz', 'Strano');
      await picks.merge('rock', 'xyz');
      final bad = p.join(dir.path, 'bad.zip');
      await BackupService(
        db: db, prefs: await SharedPreferences.getInstance(), coversDir: Directory(p.join(dir.path, 'none')),
        downloadsFile: File(p.join(dir.path, 'none.json')), deviceId: 'A',
      ).createBackup(bad);
      final here = await other();
      await mergeBackup(File(bad), here, Directory(p.join(dir.path, 'c')));
      expect((await GenrePickRepository(here).pickOf(1))?.genre, 'pop');
      expect((await rules(here)).keys, unorderedEquals(['pop', 'pop.indie']));
    });

    test('«Unisci» takes them for the same songs; what is chosen here wins', () async {
      final here = AppDatabase(NativeDatabase.memory());
      addTearDown(here.close);
      await _fill(here, root: '/other');
      await _compute(here);
      final local = GenrePickRepository(here);
      await local.setManual([1], 'rock');
      await local.rename('jazz', 'Il mio jazz');
      await mergeBackup(zip, here, Directory(p.join(dir.path, 'c')));
      expect((await local.pickOf(1))?.genre, 'rock');
      final b = await local.pickOf(2);
      expect((b?.genre, b?.style, b?.byHand), ('pop', customStyleId('pop', 'Da viaggio'), true));
      expect(await rules(here), {'jazz': ('Il mio jazz', null), 'pop': ('Canzoni', null), 'pop.indie': (null, 'pop.itpop')});
    });
  });
}
