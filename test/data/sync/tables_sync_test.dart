import 'dart:convert';

import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/play_context_kind.dart';
import 'package:codecore/core/online/credits.dart';
import 'package:codecore/data/repositories/credits_repository.dart';
import 'package:codecore/data/repositories/playlist_sync_repository.dart';
import 'package:codecore/data/repositories/track_repository.dart';
import 'package:codecore/data/repositories/track_trim.dart';
import 'package:codecore/data/sync/collection_sync.dart';
import 'package:codecore/data/backup/user_data.dart';
import 'package:codecore/data/sync/playlist_sync.dart';
import 'package:codecore/data/sync/tables_sync.dart';
import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:codecore/data/repositories/track_write_repository.dart';

/// A device: its own DB, its music folder at [root] and the files in [names].
class _Device {
  _Device(this.root, this.names) : db = AppDatabase(NativeDatabase.memory()) {
    sync = PlaylistSyncRepository(db);
  }

  final String root;
  final List<String> names;
  final AppDatabase db;
  late final PlaylistSyncRepository sync;

  Future<void> seed() async {
    final folder = await db
        .into(db.folders)
        .insert(FoldersCompanion.insert(path: root, addedAt: 1));
    await TrackWriteRepository(db).upsertBatch([
      for (final n in names)
        TracksCompanion.insert(
          path: '$root/$n.mp3',
          title: n,
          albumKey: 'k',
          format: 'mp3',
          sizeBytes: 1,
          mtimeMs: 1,
          addedAt: 1,
          artist: const Value('Art'),
          durationMs: const Value(180000),
          folderId: Value(folder),
        ),
    ]);
  }

  Future<int> id(String name) async =>
      (await TrackRepository(db).idForPath('$root/$name.mp3'))!;

  Future<void> lyrics(
    String name, {
    String? plain,
    String? synced,
    String? curiosities,
  }) async {
    final trackId = await id(name);
    await (db.update(db.tracks)..where((t) => t.id.equals(trackId))).write(
      TracksCompanion(
        lyricsPlain: Value(plain),
        lyricsSynced: Value(synced),
        curiosities: Value(curiosities),
      ),
    );
  }

  Future<void> play(
    String name,
    int at, {
    int? context,
    String? contextName,
    int ms = 1000,
  }) async => db
      .into(db.plays)
      .insert(
        PlaysCompanion.insert(
          trackId: await id(name),
          playedAt: at,
          msPlayed: Value(ms),
          context: Value(context),
          contextName: Value(contextName),
        ),
      );

  Future<void> tag(String tag, {int? color, List<String> on = const []}) async {
    final tagId = await db
        .into(db.userTags)
        .insert(UserTagsCompanion.insert(name: tag, color: Value(color)));
    for (final n in on) {
      await db
          .into(db.trackTags)
          .insert(
            TrackTagsCompanion.insert(trackId: await id(n), tagId: tagId),
          );
    }
  }

  /// This device's data as the routes send it and a client reads it back (through JSON).
  Future<TablesBundle> sent() async {
    Object? wire(Object? j) => jsonDecode(jsonEncode(j));
    final tags = await sync.tags();
    return TablesBundle(
      texts: [
        for (final t in (await sync.texts(0)).texts)
          ?TextEntry.tryParse(wire(t.toJson())),
      ],
      plays: [
        for (final p in await sync.plays())
          ?PlayEntry.tryParse(wire(p.toJson())),
      ],
      tags: [for (final t in tags.tags) ?TagEntry.tryParse(wire(t.toJson()))],
      tagged: [
        for (final t in tags.tagged) ?TaggedTrack.tryParse(wire(t.toJson())),
      ],
    );
  }

  /// What a sync from [other] does here. [mine] is what the client thinks; the tables go through the same cut
  /// as in the app, whatever [mine] says (the plan must still refuse them for a device that is not «mine»).
  Future<SyncPlan> planFrom(
    _Device other, {
    bool mine = true,
    Map<String, Object> mySettings = const {},
    Map<String, Object> theirSettings = const {},
  }) async {
    return sync.plan(
      await other.sync.export(),
      SyncSide(settings: theirSettings, tables: await other.sent()),
      resolver: await sync.resolver(),
      settings: mySettings,
      mine: mine,
      history: true,
    );
  }

  Future<void> apply(SyncPlan plan) => sync.apply(plan, applyCollections: true);

  Future<Set<(String, int)>> plays() async {
    final rows = await db.select(db.plays).get();
    final titles = {
      for (final t in await db.select(db.tracks).get()) t.id: t.title,
    };
    return {for (final r in rows) (titles[r.trackId]!, r.playedAt)};
  }

  Future<Set<(String, String)>> tagged() async {
    final names = {
      for (final t in await db.select(db.userTags).get()) t.id: t.name,
    };
    final titles = {
      for (final t in await db.select(db.tracks).get()) t.id: t.title,
    };
    return {
      for (final r in await db.select(db.trackTags).get())
        (titles[r.trackId]!, names[r.tagId]!),
    };
  }

  Future<Track> track(String name) async =>
      (await TrackRepository(db).getById(await id(name)))!;
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late _Device phone, pc;

  setUp(() async {
    phone = _Device('/storage/music', ['a', 'b', 'c']);
    pc = _Device('/home/me/Music', ['a', 'b']); // no «c», another root
    await phone.seed();
    await pc.seed();
    await phone.lyrics(
      'a',
      plain: 'La la',
      synced: '[00:01]La',
      curiosities: 'Fun',
    );
    await phone.lyrics('b', plain: 'Phone b');
    await phone.lyrics('c', plain: 'only c');
    await pc.lyrics('b', plain: 'PC b');
    await phone.play(
      'a',
      1000,
      context: PlayContextKind.playlist.index,
      contextName: 'Mix',
      ms: 5000,
    );
    await phone.play('a', 2000);
    await phone.play(
      'b',
      3000,
      context: 77,
    ); // a kind this version does not know
    await phone.play('c', 4000);
    await pc.play('a', 1000); // the same listen as the phone's first
    await pc.play('b', 5000);
    await phone.tag('rock', color: 3, on: ['a', 'b']);
    await phone.tag('sera');
    await pc.tag('ROCK', on: ['b']);
    await pc.tag('pc-only', on: ['a']);
  });
  tearDown(() async {
    await phone.db.close();
    await pc.db.close();
  });

  test('excluded entries: a bare ref of an older peer means excluded with no date; hostile input is dropped (D-1077)', () {
    const ref = TrackRef(title: 'x', relPath: 'x.mp3');
    final got = parseExcluded([
      ref.toJson(), // older peer
      {'ref': ref.toJson(), 'excluded': false, 'at': 7000},
      {'ref': ref.toJson(), 'excluded': false}, // a re-admit with no date says nothing
      {'ref': ref.toJson(), 'excluded': true, 'at': 99999999999999999}, // impossible date: no date
      'junk',
      {'ref': 'junk'},
    ]);
    expect([for (final e in got) (e.excluded, e.at)], [(true, 0), (false, 7000), (true, 0)]);
    expect(parseExcluded('nope'), isEmpty);
    expect(parseExcluded([for (var i = 0; i < kMaxExcludedTracks + 5; i++) ref.toJson()]), hasLength(kMaxExcludedTracks));
  });

  test('the plan keeps only what is new here: a text for an empty field, listens and tags not here, nothing for a track this library lacks', () async {
    final plan = await pc.planFrom(phone);
    final t = plan.collections.tables;
    expect(
      [for (final e in t.texts) e.ref.title],
      ['a'],
      reason: 'b has its text here, c is not here',
    );
    expect(
      {for (final p in t.plays) (p.ref.title, p.playedAt)},
      {('a', 2000), ('b', 3000)},
    );
    expect([for (final e in t.tags) e.name], ['sera'], reason: 'ROCK is rock');
    expect(
      [for (final e in t.tagged) '${e.ref.title}:${e.tags.join(',')}'],
      ['a:rock'],
    );
    expect(plan.isEmpty, isFalse);
  });

  test('a confirmed sync merges them without loss and without duplicates; a second one adds nothing', () async {
    await pc.apply(await pc.planFrom(phone));

    final a = await pc.track('a');
    expect(
      (a.lyricsPlain, a.lyricsSynced, a.curiosities),
      ('La la', '[00:01]La', 'Fun'),
    );
    expect(
      (await pc.track('b')).lyricsPlain,
      'PC b',
      reason: 'a text here is never replaced',
    );
    expect(await pc.plays(), {
      ('a', 1000),
      ('a', 2000),
      ('b', 3000),
      ('b', 5000),
    });
    expect(await pc.db.select(pc.db.plays).get(), hasLength(4));
    expect(await pc.tagged(), {('b', 'ROCK'), ('a', 'pc-only'), ('a', 'ROCK')});
    expect(
      [for (final t in await pc.db.select(pc.db.userTags).get()) t.name]
        ..sort(),
      ['ROCK', 'pc-only', 'sera'],
    );
    final unknown = (await pc.db.select(pc.db.plays).get()).firstWhere(
      (p) => p.playedAt == 3000,
    );
    expect(
      PlayContextKind.fromIndex(unknown.context),
      PlayContextKind.library,
      reason: 'an unknown kind reads as the library',
    );

    final again = await pc.planFrom(phone);
    expect(again.collections.tables.isEmpty, isTrue);
    expect(again.isEmpty, isTrue);
    await pc.apply(again);
    expect(await pc.db.select(pc.db.plays).get(), hasLength(4));
    expect(await pc.db.select(pc.db.trackTags).get(), hasLength(3));
  });

  test('both directions: each device ends with the union of the two, none loses anything', () async {
    await pc.apply(await pc.planFrom(phone));
    await phone.apply(await phone.planFrom(pc));
    await pc.apply(await pc.planFrom(phone));

    expect(await phone.plays(), {
      ('a', 1000),
      ('a', 2000),
      ('b', 3000),
      ('c', 4000),
      ('b', 5000),
    });
    expect(await pc.plays(), {
      ('a', 1000),
      ('a', 2000),
      ('b', 3000),
      ('b', 5000),
    }, reason: 'the listen of «c» waits for «c»');
    expect(await phone.tagged(), {
      ('a', 'rock'),
      ('b', 'rock'),
      ('a', 'pc-only'),
    });
    expect(
      {
        for (final t in await phone.db.select(phone.db.userTags).get())
          t.name.toLowerCase(),
      },
      {'rock', 'sera', 'pc-only'},
    );
    expect((await phone.track('b')).lyricsPlain, 'Phone b');
    expect((await phone.planFrom(pc)).isEmpty, isTrue);
    expect((await pc.planFrom(phone)).isEmpty, isTrue);
  });

  test('a device that is not «mine» changes nothing here: no setting, no text, no listen, no tag', () async {
    final plan = await pc.planFrom(
      phone,
      mine: false,
      mySettings: {'theme': 'notte'},
      theirSettings: {'theme': 'oled'},
    );
    expect(plan.collections.tables.isEmpty, isTrue);
    expect(plan.collections.settings, isEmpty);
    expect(plan.isEmpty, isTrue);
    await pc.apply(plan);
    expect(await pc.db.select(pc.db.plays).get(), hasLength(2));
    expect((await pc.track('a')).lyricsPlain, isNull);
  });

  test('the settings enter the plan as differences for the user to confirm, from an own device only', () async {
    final plan = await pc.planFrom(
      phone,
      mySettings: {'theme': 'notte', 'fontScale': 1.0},
      theirSettings: {'theme': 'oled', 'fontScale': 1.0, 'deviceName': 'evil'},
    );
    expect(
      [for (final c in plan.collections.settings) (c.key, c.local, c.remote)],
      [('theme', 'notte', 'oled')],
    );
  });

  test('texts come in pages: a full page names where to continue, the last one ends the list', () async {
    final big = _Device('/m', [
      for (var i = 0; i < kTextsPerPage + 5; i++) 't$i',
    ]);
    addTearDown(big.db.close);
    await big.seed();
    for (var i = 0; i < kTextsPerPage + 5; i++) {
      await big.lyrics('t$i', plain: 'w$i');
    }
    final first = await big.sync.texts(0);
    expect(first.texts, hasLength(kTextsPerPage));
    expect(first.next, isNotNull);
    final second = await big.sync.texts(first.next!);
    expect(second.texts, hasLength(5));
    expect(second.next, isNull);
    expect({
      ...first.texts.map((t) => t.ref.title),
      ...second.texts.map((t) => t.ref.title),
    }, hasLength(kTextsPerPage + 5));
  });

  test('a page with room for one row still sends the credits-only rows', () async {
    final big = _Device('/m', [for (var i = 0; i < kTextsPerPage - 1; i++) 't$i', 'c0', 'c1']);
    addTearDown(big.db.close);
    await big.seed();
    for (var i = 0; i < kTextsPerPage - 1; i++) {
      await big.lyrics('t$i', plain: 'w$i');
    }
    for (final n in ['c0', 'c1']) {
      await CreditsRepository(big.db).saveCredits(await big.id(n), [
        TrackCreditsCompanion.insert(trackId: 0, name: 'Ann', nameKey: 'ann', role: 'producer', source: 'deezer'),
      ]);
    }
    final first = await big.sync.texts(0);
    expect(first.texts, hasLength(kTextsPerPage));
    expect(first.texts.last.ref.title, 'c0');
    expect(first.next, isNotNull);
    final second = await big.sync.texts(first.next!);
    expect([for (final t in second.texts) t.ref.title], ['c1']);
    expect(second.next, isNull);
  });

  test('with the history off here no listen is kept by the plan, the rest stays', () async {
    final tables = await pc.sync.newTables(await phone.sent(), await pc.sync.resolver(), plays: false);
    expect(tables.plays, isEmpty);
    expect(tables.texts, isNotEmpty);
    expect(tables.tagged, isNotEmpty);
  });

  test('the listens that arrive move the play count and the last play of their tracks, never down', () async {
    await (pc.db.update(pc.db.tracks)..where((t) => t.title.equals('b'))).write(
      const TracksCompanion(playCount: Value(10), lastPlayedAt: Value(9000)),
    );
    await pc.apply(await pc.planFrom(phone));
    final a = await pc.track('a'), b = await pc.track('b');
    expect((a.playCount, a.lastPlayedAt), (2, 2000), reason: 'listens 1000 and 2000');
    expect((b.playCount, b.lastPlayedAt), (10, 9000), reason: 'what it had is larger');
  });

  test('a track listed many times in a bundle is one reference in the rows it becomes', () {
    const ref = TrackRef(title: 'a', relPath: 'a.mp3');
    final data = TablesBundle(
      plays: [for (var i = 1; i <= 3; i++) PlayEntry(ref: ref, playedAt: i)],
      tagged: const [TaggedTrack(ref: ref, tags: ['x', 'y'])],
    ).toBackupData();
    expect(data.refs, hasLength(1));
    expect({...data.plays.map((p) => p['track_id']), ...data.trackTags.map((p) => p['track_id'])}, {0});
  });

  test('the pairs of tags are cut to a total, the last track keeps what is left', () {
    final tagged = [
      for (var i = 0; i < 3; i++)
        TaggedTrack(ref: TrackRef(title: 't$i', relPath: 't$i.mp3'), tags: [for (var k = 0; k < 100; k++) 'g$k']),
    ];
    final many = [for (var i = 0; i < kMaxTaggedPairs ~/ 100 + 2; i++) tagged[i % 3]];
    final cut = limitTagged(many);
    expect(TablesBundle(tagged: cut).taggedCount, kMaxTaggedPairs);
    expect(limitTagged(tagged), hasLength(3), reason: 'under the limit nothing changes');
  });

  test('a device that is not «mine» is planned no favourite, saved or hearted track, whatever the caller passes', () {
    final plan = planCollections(
      const SyncSide(),
      const SyncSide(
        favorites: [FavoriteCollectionData(kind: 'album', key: 'a|b', addedAt: 5)],
        streams: [
          StreamEntry(key: 'youtube:dQw4w9WgXcQ', title: 'T', saved: true, addedAt: 9, favorite: true, favoritedAt: 9),
        ],
      ),
      mine: false,
    );
    expect(plan.additions, 0);
  });

  test('TrimEntry.tryParse: a bad date or a point that is not an int is dropped, never thrown; checkTrim has a 24 h cap', () {
    Map<String, Object?> j(Object? s, Object? e, Object? at) =>
        {'ref': const TrackRef(title: 'b', relPath: 'b.mp3').toJson(), 'trimStartMs': s, 'trimEndMs': e, 'at': at};
    final ok = TrimEntry.tryParse(j(1000, null, 5000))!;
    expect((ok.startMs, ok.endMs, ok.at), (1000, null, 5000));
    expect(TrimEntry.tryParse(j(null, null, 5000))!.startMs, isNull, reason: 'a removal');
    for (final bad in [j(1000, null, 0), j(1000, null, -1), j('1000', null, 5000), j(1000, '9', 5000), j(1.5, null, 5000), j(1000, 9.5, 5000)]) {
      expect(TrimEntry.tryParse(bad), isNull);
    }
    expect(TrimEntry.tryParse('x'), isNull);
    expect(parseTrims([j(1000, null, 5000), 'x', j('a', null, 5000)]).length, 1);
    expect(checkTrim(9000000000000000000, null, 0), TrimError.pastEnd);
    expect(checkTrim(1000, kMaxTrimMs, 0), isNull);
    expect(checkTrim(1000, kMaxTrimMs + 1, 0), TrimError.pastEnd);
  });

  test('credits and details travel in the same round: they fill a track without any, never replace the ones here', () async {
    TrackCreditsCompanion c(String n) =>
        TrackCreditsCompanion.insert(trackId: 0, name: n, nameKey: n.toLowerCase(), role: 'producer', source: 'deezer');
    await CreditsRepository(phone.db).saveCredits(await phone.id('a'), [c('Ann')]);
    await CreditsRepository(phone.db).saveCredits(await phone.id('b'), [c('Phone')]);
    await CreditsRepository(pc.db).saveCredits(await pc.id('b'), [c('Mine')]);
    await CreditsRepository(phone.db).saveIfNone(await phone.id('c'), const [], const TrackDetails(label: 'L'));
    final plan = await pc.planFrom(phone);
    expect([for (final e in plan.collections.tables.texts) e.ref.title], ['a'], reason: 'b has credits here, c is not here');
    await pc.apply(plan);
    final here = CreditsRepository(pc.db);
    expect([for (final x in (await here.portableOf(await pc.id('a'))).credits) x.name], ['Ann']);
    expect([for (final x in (await here.portableOf(await pc.id('b'))).credits) x.name], ['Mine']);
    expect((await pc.planFrom(phone)).collections.tables.texts, isEmpty, reason: 'a second round adds nothing');
  });

  TrackCreditsCompanion cr(String n) =>
      TrackCreditsCompanion.insert(trackId: 0, name: n, nameKey: n.toLowerCase(), role: 'producer', source: 'deezer');

  test('details travel too: they fill a track without any and never replace the ones here', () async {
    await CreditsRepository(phone.db).saveIfNone(await phone.id('a'), const [], const TrackDetails(label: 'Phone a'));
    await CreditsRepository(phone.db).saveIfNone(await phone.id('b'), const [], const TrackDetails(label: 'Phone b'));
    await CreditsRepository(pc.db).saveIfNone(await pc.id('b'), const [], const TrackDetails(label: 'Mine'));
    final plan = await pc.planFrom(phone);
    expect([for (final e in plan.collections.tables.texts) (e.ref.title, e.details?.label)], [('a', 'Phone a')]);
    await pc.apply(plan);
    final here = CreditsRepository(pc.db);
    expect((await here.portableOf(await pc.id('a'))).details?.label, 'Phone a');
    expect((await here.portableOf(await pc.id('b'))).details?.label, 'Mine');
  });

  test('an entry kept for its credits carries nothing already filled here', () async {
    await phone.lyrics('b', plain: 'Phone b', curiosities: 'Phone curious');
    await CreditsRepository(phone.db).saveCredits(await phone.id('b'), [cr('Phone')]);
    final e = (await pc.planFrom(phone)).collections.tables.texts.singleWhere((e) => e.ref.title == 'b');
    expect((e.plain, e.curiosities, e.credits.length), (null, 'Phone curious', 1), reason: 'PC b already has its lyrics');
    await CreditsRepository(pc.db).saveCredits(await pc.id('b'), [cr('Mine')]);
    await phone.lyrics('b', plain: 'Phone b');
    final again = (await pc.planFrom(phone)).collections.tables.texts.where((e) => e.ref.title == 'b');
    expect(again, isEmpty);
  });

  Future<int> streamRow(_Device d, String key, {bool saved = true}) => d.db.into(d.db.tracks).insert(
    TracksCompanion.insert(
      path: 'stream:youtube:$key', title: key, albumKey: 'stream|x', format: 'mp3', sizeBytes: 1, mtimeMs: 1,
      addedAt: 1, kind: const Value(2), saved: Value(saved),
    ),
  );

  Future<SyncPlan> planWithStreams(_Device from, _Device to) async => to.sync.plan(
    await from.sync.export(),
    SyncSide(streams: await from.sync.streams(), tables: await from.sent()),
    resolver: await to.sync.resolver(),
    settings: const {},
    mine: true,
    history: true,
  );

  test('a stream saved by this same sync brings its credits in the same round; one not saved by it is left out', () async {
    final saved = await streamRow(phone, 'abcdefghijk');
    await CreditsRepository(phone.db).saveCredits(saved, [cr('Ann')]);
    // Unsaved on the phone: it is not sent, so it can never come in.
    await CreditsRepository(phone.db).saveCredits(await streamRow(phone, 'bcdefghijkl', saved: false), [cr('Bob')]);
    final plan = await planWithStreams(phone, pc);
    expect([for (final e in plan.collections.tables.texts) ?e.ref.streamKey], ['youtube:abcdefghijk']);
    await pc.sync.apply(plan, applyCollections: true);
    final rows = await (pc.db.select(pc.db.tracks)..where((t) => t.kind.equals(2))).get();
    expect([for (final r in rows) r.path], ['stream:youtube:abcdefghijk']);
    expect((await CreditsRepository(pc.db).portableOf(rows.single.id)).credits.single.name, 'Ann');
  });

  test('apply never makes a streamed row for a text: an entry whose row is not here is skipped', () async {
    const entry = TextEntry(
      ref: TrackRef(title: 'x', streamKey: 'youtube:abcdefghijk'),
      plain: 'words',
      credits: [],
    );
    await pc.sync.apply(const SyncPlan([], CollectionPlan(tables: TablesBundle(texts: [entry]))), applyCollections: true);
    expect(await (pc.db.select(pc.db.tracks)..where((t) => t.kind.equals(2))).get(), isEmpty);
  });
}
