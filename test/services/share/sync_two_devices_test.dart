import 'dart:convert';
import 'dart:io';

import 'package:codecore/core/clock.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/favorite_collections_repository.dart';
import 'package:codecore/data/repositories/playlist_repository.dart';
import 'package:codecore/data/repositories/playlist_sync_repository.dart';
import 'package:codecore/data/repositories/track_kinds.dart' show kStreamKind;
import 'package:codecore/data/repositories/track_repository.dart';
import 'package:codecore/data/repositories/track_traits_repository.dart';
import 'package:codecore/data/manual_traits.dart';
import 'package:codecore/data/repositories/trim_policy.dart';
import 'package:codecore/data/settings/settings_store.dart';
import 'package:codecore/core/online/yt_types.dart';
import 'package:codecore/data/sync/collection_sync.dart';
import 'package:codecore/services/share/device_identity.dart';
import 'package:codecore/services/share/lan_client.dart';
import 'package:codecore/services/share/offer_node.dart';
import 'package:codecore/services/share/offers.dart';
import 'package:codecore/services/share/sync_client.dart';
import 'package:codecore/services/share/sync_routes.dart';
import 'package:codecore/data/sync/playlist_sync.dart';
import 'package:codecore/data/sync/settings_sync.dart';
import 'package:codecore/core/share/track_ref.dart';
import 'package:codecore/data/sync/tables_sync.dart';
import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:codecore/providers/database_providers.dart';
import 'package:codecore/providers/hub_routes.dart';
import 'package:codecore/providers/settings_providers.dart';
import 'package:codecore/services/share/pairing.dart';
import 'package:codecore/services/share/trusted_devices.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:codecore/data/repositories/stream_row_repository.dart';
import 'package:codecore/data/repositories/track_write_repository.dart';
import '../../support/temp_dir.dart';

// Two devices, two in-memory DBs, the plan and the apply of the app (no network): the sync in both directions, with
// changes and deletions on both sides, must converge in two rounds, do nothing in the third and never touch a file
// or a library row (D-668, D-709).

int _clock = 0;
int _current = 0;
List<int> _skew = [0, 0, 0];

YtResult _yt(String id) =>
    YtResult(id: id, title: 'T$id', channel: 'Ch', duration: null);
const _s1 = 'aaaaaaaaaaa', _s2 = 'bbbbbbbbbbb', _s3 = 'ccccccccccc';

class _Dev {
  _Dev(this.i, this.dir) : db = AppDatabase(NativeDatabase.memory()) {
    playlists = PlaylistRepository(db);
    sync = PlaylistSyncRepository(db);
    tracks = TrackRepository(db);
    streamRows = StreamRowRepository(db);
    trackWrites = TrackWriteRepository(db);
    favorites = FavoriteCollectionsRepository(db);
  }

  final int i;
  final Directory dir;
  final AppDatabase db;
  late final PlaylistRepository playlists;
  late final PlaylistSyncRepository sync;
  late final TrackRepository tracks;
  late StreamRowRepository streamRows;
  late TrackWriteRepository trackWrites;
  late final FavoriteCollectionsRepository favorites;
  AppSettings settings = const AppSettings();

  String get root => p.join(dir.path, 'dev$i');

  /// Three tracks with a real (fake) file each, the same names on both devices under another root.
  Future<void> seed() async {
    Directory(root).createSync(recursive: true);
    final folder = await db
        .into(db.folders)
        .insert(FoldersCompanion.insert(path: root, addedAt: 1));
    for (final n in ['a', 'b', 'c']) {
      File(p.join(root, '$n.mp3')).writeAsStringSync('audio $i $n');
    }
    await trackWrites.upsertBatch([
      for (final n in ['a', 'b', 'c'])
        TracksCompanion.insert(
          path: p.join(root, '$n.mp3'),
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

  Future<int> id(String n) async =>
      (await tracks.idForPath(p.join(root, '$n.mp3')))!;

  Future<void> at(Future<void> Function() op) async {
    _current = i;
    _clock += 1000;
    await op();
  }

  Future<String> playlistId(String name) async =>
      (await sync.local()).firstWhere((l) => l.name == name).uuid;

  Future<int> playlistRow(String name) async =>
      (await sync.local()).firstWhere((l) => l.name == name).id;

  Future<void> setLyrics(String n, String text) =>
      (db.update(db.tracks)
            ..where((t) => t.path.equals(p.join(root, '$n.mp3'))))
          .write(TracksCompanion(lyricsPlain: Value(text)));

  Future<void> play(String n, int at) async => db
      .into(db.plays)
      .insert(
        PlaysCompanion.insert(
          trackId: await id(n),
          playedAt: at,
          msPlayed: const Value(1000),
        ),
      );

  Future<void> save(String k) => streamRows.saveStream(_yt(k));

  Future<void> unsave(String k) => streamRows.setSaved('youtube:$k', false);

  Future<void> heart(String k, bool on) async =>
      trackWrites.setFavoriteMany([await streamRows.ensureStreamRow(_yt(k))], on);

  /// Everything a sync is meant to make equal, with playlists by uuid so a rename shows.
  Future<String> state() async {
    final pl = <String>[];
    for (final l in await sync.local()) {
      final titles = [
        for (final t in l.trackIds) (await tracks.getById(t))!.title,
      ];
      pl.add('${l.uuid}:${l.name}:${titles.join(",")}');
    }
    pl.sort();
    final fav = [for (final f in await sync.favorites()) '${f.kind}/${f.key}']
      ..sort();
    final st = await sync.streams();
    final saved = [
      for (final s in st)
        if (s.saved) s.key,
    ]..sort();
    final hearts = [
      for (final s in st)
        if (s.favorite) s.key,
    ]..sort();
    final tx = [
      for (final t in (await sync.texts(0)).texts) '${t.ref.title}:${t.plain}',
    ]..sort();
    final plays = [
      for (final r in await db.select(db.plays).get())
        '${(await tracks.getById(r.trackId))!.title}@${r.playedAt}',
    ]..sort();
    return 'PL=$pl FAV=$fav SAVED=$saved HEART=$hearts TEXT=$tx PLAYS=$plays SET=${syncedSettings(settings)}';
  }

  /// The library rows (kind 0) without the lyrics, which a sync may legitimately fill.
  Future<String> library() async =>
      (await db
              .customSelect(
                'SELECT id,path,title,artist,is_favorite,sha256 FROM tracks WHERE kind = 0 ORDER BY id',
              )
              .get())
          .map((r) => r.data.toString())
          .join('|');

  Future<Set<String>> tombstoneKeys() async => {
    for (final t in await sync.tombstones())
      '${t.kind}/${t.key}@${t.deletedAt}',
  };
}

Future<SyncPlan> _plan(_Dev me, _Dev other, {required bool mine}) async {
  _current = me.i;
  // The other device's data as the routes send it: through JSON (and, as the client does for a device that is not
  // «mine», nothing but the playlists is read).
  Object? wire(Object? j) => jsonDecode(jsonEncode(j));
  final side = !mine
      ? const SyncSide()
      : SyncSide(
          favorites: await other.sync.favorites(),
          streams: await other.sync.streams(),
          tombstones: await other.sync.tombstones(),
          settings: syncedSettings(other.settings),
          tables: TablesBundle(
            texts: [for (final t in (await other.sync.texts(0)).texts) ?TextEntry.tryParse(wire(t.toJson()))],
            plays: [for (final x in await other.sync.plays()) ?PlayEntry.tryParse(wire(x.toJson()))],
            excluded: parseExcluded(wire([for (final e in await other.sync.excluded()) e.toJson()])),
            trims: parseTrims(wire([for (final e in await other.sync.trims()) e.toJson()])),
            traits: parseTraits(wire([for (final e in await other.sync.traits()) e.toJson()])),
          ),
        );
  return me.sync.plan(
    await other.sync.export(),
    side,
    resolver: await me.sync.resolver(),
    settings: syncedSettings(me.settings),
    mine: mine,
    history: true,
  );
}

/// One sync of [me] from [other], as the user would confirm it everything (settings included). False: nothing to do.
Future<bool> _pull(_Dev me, _Dev other, {bool mine = true}) async {
  _clock += 1000;
  final plan = await _plan(me, other, mine: mine);
  if (plan.isEmpty) return false;
  _current = me.i;
  await me.sync.apply(
    plan,
    applyCollections: true,
    resolver: await me.sync.resolver(),
  );
  me.settings = applySettings(me.settings, plan.collections.settings);
  return true;
}

/// A round: each pulls from the other, in [order].
Future<bool> _round(_Dev a, _Dev b, {bool aFirst = true}) async {
  final x = aFirst ? await _pull(a, b) : await _pull(b, a);
  final y = aFirst ? await _pull(b, a) : await _pull(a, b);
  return x || y;
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late Directory dir;
  late _Dev a, b, c;

  setUp(() async {
    dir = tempDir('sync-two');
    _clock = DateTime.now().millisecondsSinceEpoch - 5 * 86400000;
    _skew = [0, 0, 0];
    nowMsOverride = () => _clock + _skew[_current];
    a = _Dev(0, dir);
    b = _Dev(1, dir);
    c = _Dev(2, dir);
    await a.seed();
    await b.seed();
    await c.seed();
  });
  tearDown(() async {
    nowMsOverride = null;
    await a.db.close();
    await b.db.close();
    await c.db.close();
  });

  Future<void> expectConverged(String why) async {
    expect(await b.state(), await a.state(), reason: why);
  }

  /// Two rounds make both sides equal, the third has an empty plan both ways and changes nothing.
  Future<void> twoRoundsThenQuiet(String phase, {bool aFirst = true}) async {
    await _round(a, b, aFirst: aFirst);
    await _round(a, b, aFirst: !aFirst);
    await expectConverged('$phase: not equal after 2 rounds');
    final before = [await a.state(), await b.state()];
    expect(
      (await _plan(a, b, mine: true)).isEmpty,
      isTrue,
      reason: '$phase: a<-b plan not empty in round 3',
    );
    expect(
      (await _plan(b, a, mine: true)).isEmpty,
      isTrue,
      reason: '$phase: b<-a plan not empty in round 3',
    );
    expect(
      await _round(a, b),
      isFalse,
      reason: '$phase: round 3 changed something',
    );
    expect(
      [await a.state(), await b.state()],
      before,
      reason: '$phase: round 3 changed the state',
    );
  }

  /// [strict]: the clocks agree, so the later action wins and the deletions below must show; with skewed clocks only
  /// the convergence is checked (a deletion stamped earlier than a creation loses, as it should).
  Future<void> scenario({bool strict = true}) async {
    final libraryBefore = [await a.library(), await b.library()];

    // Phase 1: both sides create things, in different order; settings differ on one allowed key.
    await a.at(() async {
      final pa = await a.playlists.create('PA');
      await a.playlists.addTracks(pa, [await a.id('a'), await a.id('b')]);
      await a.playlists.create('PX');
    });
    await b.at(() async {
      final pb = await b.playlists.create('PB');
      await b.playlists.addTracks(pb, [await b.id('b'), await b.id('c')]);
    });
    await a.at(() async {
      await a.favorites.toggle('album', 'art|alb0');
      await a.save(_s1);
      await a.save(_s2);
      await a.heart(_s1, true);
      await a.setLyrics('a', 'lyrics of a');
      await a.play('a', 1000);
    });
    await b.at(() async {
      await b.favorites.toggle('album', 'art|alb1');
      await b.save(_s3);
      await b.heart(_s2, true);
      await b.setLyrics('b', 'lyrics of b');
      await b.play('b', 2000);
    });
    b.settings = b.settings.copyWith(theme: 'oled');
    await twoRoundsThenQuiet('phase 1');
    expect(a.settings.theme, 'oled', reason: 'the chosen setting is applied');
    expect((await a.state()).contains('PX'), isTrue);

    // Phase 2: deletions and edits on both sides, the other way round.
    await b.at(() async {
      await b.playlists.delete(await b.playlistRow('PX'));
      await b.playlists.rename(await b.playlistRow('PA'), 'PA2');
      await b.heart(_s1, false);
      await b.unsave(_s2);
    });
    await a.at(() async {
      await a.playlists.delete(await a.playlistRow('PB'));
      await a.favorites.toggle(
        'album',
        'art|alb1',
      ); // un-favourite what b added
      await a.unsave(_s3);
      await a.favorites.toggle('playlist', await a.playlistId('PA'));
      await a.play('c', 3000);
      await a.setLyrics('c', 'lyrics of c');
    });
    await twoRoundsThenQuiet('phase 2', aFirst: false);
    final s = await a.state();
    if (strict) {
      expect(s.contains('PX'), isFalse, reason: 'PX deleted on b');
      expect(s.contains(':PB:'), isFalse, reason: 'PB deleted on a');
      expect(s.contains('PA2'), isTrue, reason: 'rename travelled');
      expect(s.contains('youtube:$_s3'), isFalse, reason: 'unsaved on a');
    }

    // Phase 3: same-item edits, a heart and a favourite put back after the deletion, a new playlist.
    await a.at(() async {
      await a.favorites.toggle('album', 'art|alb1');
      await a.heart(_s1, true);
    });
    await b.at(() async {
      await b.playlists.create('PN');
      await b.save(_s3);
    });
    await twoRoundsThenQuiet('phase 3');

    // Nothing but data changed: no file and no library row.
    for (final d in [a, b]) {
      for (final n in ['a', 'b', 'c']) {
        expect(
          File(p.join(d.root, '$n.mp3')).existsSync(),
          isTrue,
          reason: 'file $n of dev${d.i} is gone',
        );
        expect(
          File(p.join(d.root, '$n.mp3')).readAsStringSync(),
          'audio ${d.i} $n',
        );
      }
    }
    expect(
      [await a.library(), await b.library()],
      libraryBefore,
      reason: 'kind 0 rows changed',
    );
  }

  test(
    'two own devices converge in two rounds, the third changes nothing, no file or library row is touched',
    () => scenario(),
  );

  test('the same scenario with clocks a few minutes apart still converges and stays quiet', () async {
    _skew = [0, 4 * 60 * 1000, 0];
    await scenario(strict: false);
    _skew = [0, -7 * 60 * 1000, 0];
    await a.at(() async => a.playlists.create('PLate'));
    await b.at(() async => b.playlists.create('PEarly'));
    await twoRoundsThenQuiet('skewed clocks');
  });

  test('the exclusion from the statistics: last write wins in both directions, a re-admit included (D-1077)', () async {
    Future<bool> flag(_Dev d, String n) async =>
        (await (d.db.select(d.db.tracks)..where((t) => t.title.equals(n))).getSingle()).excludeFromStats;
    Future<void> set(_Dev d, String n, bool v) => d.at(() async => d.trackWrites.setExcludeFromStats([await d.id(n)], v));
    await set(a, 'b', true);
    expect(await _pull(b, a), isTrue);
    expect([await flag(b, 'b'), await flag(b, 'a')], [true, false]);
    // b re-admits it later: a pull of b from a (older exclusion) changes nothing, a pull of a from b re-admits it.
    await set(b, 'b', false);
    expect(await _pull(b, a), isFalse);
    expect(await flag(b, 'b'), isFalse);
    expect(await _pull(a, b), isTrue);
    expect(await flag(a, 'b'), isFalse);
    // And the other way: a excludes it again, later than b's re-admit.
    await set(a, 'b', true);
    expect(await _pull(b, a), isTrue);
    expect(await flag(b, 'b'), isTrue);
    expect((await _plan(a, b, mine: true)).isEmpty, isTrue);
    expect((await _plan(b, a, mine: true)).isEmpty, isTrue);
  });

  test('the exclusion from the statistics: the same date with different flags converges on «excluded»', () async {
    Future<void> raw(_Dev d, bool v) async => (d.db.update(d.db.tracks)..where((t) => t.title.equals('b')))
        .write(TracksCompanion(excludeFromStats: Value(v), excludeFromStatsAt: const Value(5000)));
    Future<bool> flag(_Dev d) async =>
        (await (d.db.select(d.db.tracks)..where((t) => t.title.equals('b'))).getSingle()).excludeFromStats;
    await raw(a, true);
    await raw(b, false);
    await _pull(b, a);
    await _pull(a, b);
    expect([await flag(a), await flag(b)], [true, true]);
  });

  test('the trim: newest wins in both directions, a removal included; invalid points and old packages change nothing (R-397)', () async {
    Future<(int?, int?, int?)> trim(_Dev d) async {
      final t = await (d.db.select(d.db.tracks)..where((t) => t.title.equals('b'))).getSingle();
      return (t.trimStartMs, t.trimEndMs, t.trimUpdatedAt);
    }

    Future<void> raw(_Dev d, int? s, int? e, int? at) => (d.db.update(d.db.tracks)..where((t) => t.title.equals('b')))
        .write(TracksCompanion(trimStartMs: Value(s), trimEndMs: Value(e), trimUpdatedAt: Value(at)));
    await raw(a, 10000, 100000, 5000);
    expect(await _pull(b, a), isTrue);
    expect(await trim(b), (10000, 100000, 5000));
    // b changes it later: a pull of b from a changes nothing, a pull of a from b takes it.
    await raw(b, 20000, null, 6000);
    expect(await _pull(b, a), isFalse);
    expect(await _pull(a, b), isTrue);
    expect(await trim(a), (20000, null, 6000));
    // A removal is dated and wins over the older trim.
    await raw(a, null, null, 7000);
    expect(await _pull(b, a), isTrue);
    expect(await trim(b), (null, null, 7000));
    // The same date: nothing moves.
    await raw(a, 30000, null, 7000);
    expect(await _pull(b, a), isFalse);
    // A point past the local file (180000 ms) is ignored.
    await raw(a, 10000, 999999, 9000);
    expect(await _pull(b, a), isFalse);
    expect(await trim(b), (null, null, 7000));
    // A package from an app without the fields (no `trims` key) leaves the local trim alone, even with a newer valid one there.
    await raw(a, 10000, 100000, 9500);
    await raw(b, 40000, null, 8000);
    final old = await a.sync.plan(await a.sync.export(), const SyncSide(), resolver: await b.sync.resolver(), settings: const {}, mine: true, history: true);
    expect(old.collections.tables.trims, isEmpty);
    expect(parseTrims(null), isEmpty);
    expect((await _plan(b, a, mine: true)).collections.tables.trims.single.at, 9500, reason: 'with the key, the newer one comes');
    expect(await trim(b), (40000, null, 8000));
    expect(TrimEntry.tryParse({'ref': const TrackRef(title: 'b', relPath: 'b.mp3').toJson(), 'trimStartMs': 1}), isNull, reason: 'no date');
  });

  test('trim: a file swap here is not a removal for the others; a sender file of another length is ignored; the newest wins at apply', () async {
    Future<(int?, int?, int?)> trim(_Dev d) async {
      final t = await (d.db.select(d.db.tracks)..where((t) => t.title.equals('b'))).getSingle();
      return (t.trimStartMs, t.trimEndMs, t.trimUpdatedAt);
    }

    Future<void> raw(_Dev d, int? s, int? e, int? at) => (d.db.update(d.db.tracks)..where((t) => t.title.equals('b')))
        .write(TracksCompanion(trimStartMs: Value(s), trimEndMs: Value(e), trimUpdatedAt: Value(at)));
    await raw(a, 10000, 100000, 5000);
    expect(await _pull(b, a), isTrue);
    // b swaps the file for a longer rip: the trim goes by itself, with the old date.
    final row = await (b.db.select(b.db.tracks)..where((t) => t.title.equals('b'))).getSingle();
    final drop = TrimPolicy.onDurationChanged(row, 240000)!;
    await (b.db.update(b.db.tracks)..where((t) => t.title.equals('b'))).write(drop.copyWith(durationMs: const Value(240000)));
    expect(await trim(b), (null, null, 5000));
    expect(await _pull(a, b), isFalse, reason: 'not a removal by the user');
    expect(await trim(a), (10000, 100000, 5000));
    // a trims again on its 180 s file: b's file lasts 240 s, so the points would cut another audio.
    await raw(a, 20000, 90000, 6000);
    expect(await _pull(b, a), isFalse);
    expect(await trim(b), (null, null, 5000));
    // The same file again: the trim comes; but a trim made on b after the plan survives the apply.
    await (b.db.update(b.db.tracks)..where((t) => t.title.equals('b'))).write(const TracksCompanion(durationMs: Value(180000)));
    final plan = await _plan(b, a, mine: true);
    expect(plan.collections.tables.trims.single.at, 6000);
    await raw(b, 30000, null, 9000);
    _current = b.i;
    await b.sync.apply(plan, applyCollections: true, resolver: await b.sync.resolver());
    expect(await trim(b), (30000, null, 9000));
  });

  test('trims: a duplicate entry for one track keeps the newest; a trim of a stream row is not carried', () async {
    const r = TrackRef(title: 'b', relPath: 'b.mp3', artist: 'Art', durationMs: 180000);
    final remote = TablesBundle(trims: [
      TrimEntry(ref: r, startMs: 10000, endMs: 100000, at: 8000),
      TrimEntry(ref: r, startMs: 20000, endMs: 100000, at: 9000),
      TrimEntry(ref: r, startMs: 30000, endMs: 100000, at: 7000),
    ]);
    final news = await b.sync.newTables(remote, await b.sync.resolver());
    expect([for (final e in news.trims) (e.startMs, e.at)], [(20000, 9000)]);
    // A removal with no points is accepted whatever the length; a half-open one is checked.
    final half = await b.sync.newTables(
        TablesBundle(trims: [TrimEntry(ref: r, endMs: 3000, at: 9000)]), await b.sync.resolver());
    expect(half.trims, isEmpty, reason: 'under 5 s');
    await b.db.into(b.db.tracks).insert(TracksCompanion.insert(
        path: 'stream:x', title: 's', albumKey: 'k', format: '', sizeBytes: 0, mtimeMs: 0, addedAt: 1,
        kind: const Value(kStreamKind), trimStartMs: const Value(1000), trimUpdatedAt: const Value(5)));
    expect(await b.sync.trims(), isEmpty, reason: 'only library tracks');
  });

  test('trims over the routes: a device that is not «mine» gets none, a «mine» one gets them, and the client reads the key', () async {
    final ids = Directory(p.join(dir.path, 'ids2'));
    final idA = await DeviceIdentity.loadOrCreate(Directory(p.join(ids.path, 'a')));
    final idB = await DeviceIdentity.loadOrCreate(Directory(p.join(ids.path, 'b')));
    await (b.db.update(b.db.tracks)..where((t) => t.title.equals('b')))
        .write(const TracksCompanion(trimStartMs: Value(10000), trimEndMs: Value(100000), trimUpdatedAt: Value(5000)));
    var mine = false;
    final node = OfferNode(
      OfferService(deviceId: 'b', deviceName: 'B', allowLoopback: true),
      allowLoopback: true,
      identity: idB,
      secureRoutes: {
        '/sync': buildSyncRouter(
          export: b.sync.export,
          exportFavorites: b.sync.favorites,
          exportStreams: b.sync.streams,
          exportTombstones: b.sync.tombstones,
          exportSettings: () async => <String, Object>{},
          exportPlays: b.sync.plays,
          exportExcluded: b.sync.excluded,
          exportTrims: b.sync.trims,
          exportTraits: b.sync.traits,
          exportTexts: b.sync.texts,
          isTrusted: (fp) => fp == idA.fingerprint,
          isMine: (fp) => mine && fp == idA.fingerprint,
          onWant: (host, fp, req) async => 0,
        ).call,
      },
    );
    await node.start();
    addTearDown(node.stop);
    final client = SyncClient(LanClient(identity: idA));
    Future<List<TrimEntry>> fetch(bool asMine) async => (await client.collections('127.0.0.1', node.tlsPort!,
            pin: idB.fingerprint, mine: asMine, keepTexts: (page) async => page))
        .tables
        .trims;
    await TrackTraitsRepository(b.db).editManual(
        [await b.id('b')], (bpm: (100,), level: null, sung: null, langs: null), now: 6000);
    Future<List<TraitsEntry>> traits(bool asMine) async =>
        (await client.collections('127.0.0.1', node.tlsPort!, pin: idB.fingerprint, mine: asMine, keepTexts: (page) async => page))
            .tables
            .traits;
    mine = true;
    expect((await traits(true)).single.manual.bpm, 100);
    mine = false;
    expect(await traits(false), isEmpty);
    expect(await traits(true), isEmpty);
    mine = true;
    final got = await fetch(true);
    expect([for (final e in got) (e.ref.title, e.startMs, e.endMs, e.at)], [('b', 10000, 100000, 5000)]);
    mine = false;
    expect(await fetch(false), isEmpty);
    expect(await fetch(true), isEmpty, reason: 'the server does not trust it as «mine»: empty trims');
  });

  group('traits (R-438)', () {
    Future<ManualTraits?> manual(_Dev d, String n) async =>
        (await TrackTraitsRepository(d.db).manualTraits([await d.id(n)])).values.firstOrNull;
    Future<void> edit(_Dev d, String n, ManualEdit e) => d.at(
        () async => TrackTraitsRepository(d.db).editManual([await d.id(n)], e, now: _clock));
    const ManualEdit bpm120 = (bpm: (120,), level: null, sung: null, langs: null);
    const ManualEdit auto = (bpm: (null,), level: null, sung: null, langs: null);

    for (final (label, first, later) in [('A corrects, B goes back to automatic', bpm120, auto), ('the other way round', auto, bpm120)]) {
      test('$label: the later one wins on both', () async {
        await edit(a, 'b', first);
        await edit(b, 'b', later);
        await _round(a, b);
        final expected = later.bpm!.$1;
        expect((await manual(a, 'b'))!.bpm, expected);
        expect((await manual(b, 'b'))!.bpm, expected);
        expect((await manual(a, 'b'))!.updatedAt, (await manual(b, 'b'))!.updatedAt);
        expect(await _round(a, b), isFalse);
      });
    }

    test('a saved streamed track takes its correction in the same sync that saves it', () async {
      await a.at(() async {
        await a.save(_s1);
        final row = (await a.streamRows.streamRow('youtube:$_s1'))!;
        await TrackTraitsRepository(a.db).editManual([row.id], bpm120, now: _clock);
      });
      await _pull(b, a);
      final row = (await b.streamRows.streamRow('youtube:$_s1'))!;
      expect((await TrackTraitsRepository(b.db).manualTraits([row.id]))[row.id]!.bpm, 120);
    });

    /// [d] downloaded [_s1] as the file [n] (as the app does: the video id stays on the row).
    Future<void> download(_Dev d, String n) async => d.streamRows.setVideoId(await d.id(n), 'youtube:$_s1');
    Future<void> saveAndCorrect(_Dev d) => d.at(() async {
      await d.save(_s1);
      final row = (await d.streamRows.streamRow('youtube:$_s1'))!;
      await TrackTraitsRepository(d.db).editManual([row.id], bpm120, now: _clock);
    });
    Future<SyncPlan> syncWithFile(_Dev me, _Dev other) async {
      _clock += 1000;
      bool has(String k) => k == 'youtube:$_s1';
      final side = SyncSide(
        streams: await other.sync.streams(),
        tables: TablesBundle(traits: await other.sync.traits()),
      );
      _current = me.i;
      final plan = await me.sync.plan(await other.sync.export(), side,
          resolver: await me.sync.resolver(), settings: const {}, mine: true, history: true, hasFile: has);
      await me.sync.apply(plan, applyCollections: true, hasFile: has, resolver: await me.sync.resolver());
      return plan;
    }

    test('saved stream there, downloaded file here: the file row takes it, then nothing is left', () async {
      await saveAndCorrect(a);
      await download(b, 'c');
      await syncWithFile(b, a);
      expect((await manual(b, 'c'))!.bpm, 120);
      expect((await syncWithFile(b, a)).collections.tables.traits, isEmpty);
    });

    test('a stream the plan refuses to save does not stay in the plan for ever', () async {
      await saveAndCorrect(a);
      // The file is here but its row cannot be found (no video id), and the lyrics travel the same way.
      expect((await syncWithFile(b, a)).collections.tables.traits, isEmpty);
    });

    test('a date stored far ahead here does not keep the other device out', () async {
      await edit(a, 'b', bpm120);
      await TrackTraitsRepository(b.db).applyManual(await b.id('b'),
          ManualTraits(bpm: 90, updatedAt: _clock + const Duration(days: 365).inMilliseconds));
      expect(await _pull(b, a), isTrue);
      expect((await manual(b, 'b'))!.bpm, 120);
    });

    test('over the cap the newest corrections are the ones sent', () async {
      await a.db.customStatement(
          'WITH RECURSIVE n(i) AS (SELECT 1 UNION ALL SELECT i + 1 FROM n WHERE i < ${kMaxExcludedTracks + 1}) '
          'INSERT INTO tracks (path, title, album_key, format, size_bytes, mtime_ms, added_at) '
          "SELECT '/x/' || i || '.mp3', 'x' || i, 'k', 'mp3', 1, 1, 1 FROM n");
      await a.db.customStatement(
          "INSERT INTO track_traits (track_id, my_updated_at) SELECT id, id FROM tracks WHERE path LIKE '/x/%'");
      final sent = await a.sync.traits();
      expect(sent.length, kMaxExcludedTracks);
      expect(sent.map((e) => e.ref.title), isNot(contains('x1')));
      expect(sent.first.ref.title, 'x${kMaxExcludedTracks + 1}');
    });

    test('the app routes send the corrections', () async {
      SharedPreferences.setMockInitialValues({});
      final container = ProviderContainer(overrides: [
        databaseProvider.overrideWithValue(b.db),
        settingsStoreProvider.overrideWithValue(SettingsStore(await SharedPreferences.getInstance())),
      ]);
      addTearDown(container.dispose);
      final ids = Directory(p.join(dir.path, 'ids3'));
      final idA = await DeviceIdentity.loadOrCreate(Directory(p.join(ids.path, 'a')));
      final idB = await DeviceIdentity.loadOrCreate(Directory(p.join(ids.path, 'b')));
      await edit(b, 'b', bpm120);
      final node = OfferNode(
        OfferService(deviceId: 'b', deviceName: 'B', allowLoopback: true),
        allowLoopback: true,
        identity: idB,
        secureRoutes: hubSecureRoutes(
          read: container.read,
          trusted: () => TrustedDevices(
              [TrustedDevice(id: 'a', name: 'A', fingerprint: idA.fingerprint, pairedAt: 1, mine: true)]),
          pairing: PairingServer(ownFingerprint: idB.fingerprint, ownId: 'b', ownName: 'B'),
          onWant: (host, fp, req) async => 0,
          continueHost: () => null,
          hostOf: () => throw UnimplementedError(),
          move: (request) => throw UnimplementedError(),
        ),
      );
      await node.start();
      addTearDown(node.stop);
      final side = await SyncClient(LanClient(identity: idA))
          .collections('127.0.0.1', node.tlsPort!, pin: idB.fingerprint, mine: true, keepTexts: (page) async => page);
      expect(side.tables.traits.single.manual.bpm, 120);
    });

    test('a not «mine» device neither sends nor takes them', () async {
      await edit(a, 'b', bpm120);
      expect((await _plan(b, a, mine: false)).collections.tables.traits, isEmpty);
    });

    test('absurd entries are dropped one by one, the rest of the packet goes on', () async {
      const r = TrackRef(title: 'b', relPath: 'b.mp3', artist: 'Art', durationMs: 180000);
      final at = _clock;
      Map<String, Object?> e(Map<String, Object?> m) => {'ref': r.toJson(), 'updatedAt': at, ...m};
      final bad = [
        e({'bpm': 5000}), e({'level': 9}), e({'lang': 'xx'}), e({'lang2': 'it'}), e({'bpm': '120'}), e({'sung': 1}),
        e({'level': 1.5}), e({'bpm': 100, 'updatedAt': DateTime(2099).millisecondsSinceEpoch}),
        e({'updatedAt': 'now'}), {'ref': r.toJson(), 'bpm': 100}, {'updatedAt': at}, 'junk', null,
      ];
      expect(parseTraits(jsonDecode(jsonEncode(bad))), isEmpty);
      expect(parseTraits({'not': 'a list'}), isEmpty);
      expect(parseTraits(null), isEmpty, reason: 'an older app sends no list');
      expect(parseTraits([...bad, e({'bpm': 90})]).single.manual.bpm, 90);
      expect(parseTraits(List.filled(kMaxExcludedTracks + 5, e({'bpm': 90}))).length, kMaxExcludedTracks);
      // Only the good entry of a song of this library is applied; an unknown song is ignored.
      final news = await b.sync.newTables(
          TablesBundle(traits: parseTraits([
            e({'bpm': 90}),
            {'ref': const TrackRef(title: 'zz', relPath: 'zz.mp3').toJson(), 'bpm': 90, 'updatedAt': at},
          ])),
          await b.sync.resolver());
      expect(news.traits.single.ref.title, 'b');
      expect(news.isEmpty, isFalse);
    });

    test('a correction made after the preview survives the apply', () async {
      await edit(a, 'b', bpm120);
      final plan = await _plan(b, a, mine: true);
      await edit(b, 'b', (bpm: (80,), level: null, sung: null, langs: null));
      _current = b.i;
      await b.sync.apply(plan, applyCollections: true, resolver: await b.sync.resolver());
      expect((await manual(b, 'b'))!.bpm, 80);
    });
  });

  test('a device that is not «mine» gets no tombstone and no deletion, only playlists are added', () async {
    // Both sides have history with deletions, as in the scenario.
    await a.at(() async {
      final pa = await a.playlists.create('PA');
      await a.playlists.addTracks(pa, [await a.id('a')]);
      await a.playlists.create('PX');
      await a.favorites.toggle('album', 'art|alb0');
      await a.save(_s1);
      await a.setLyrics('a', 'lyrics of a');
      await a.play('a', 1000);
    });
    await b.at(() async {
      await b.playlists.create('PB');
      await b.favorites.toggle('album', 'art|alb1');
      await b.favorites.toggle('album', 'art|alb2');
      await b.favorites.toggle('album', 'art|alb2'); // a tombstone here
      await b.save(_s3);
      await b.save(_s2);
      await b.unsave(_s2); // and a deleted saved stream
      await b.setLyrics('b', 'lyrics of b');
      await b.play('b', 2000);
    });
    await b.at(() async => b.playlists.delete(await b.playlistRow('PB')));
    await b.at(() async => b.playlists.create('PB2'));
    b.settings = b.settings.copyWith(theme: 'oled');

    final libraryBefore = [await a.library(), await b.library()];
    final tombsBefore = [await a.tombstoneKeys(), await b.tombstoneKeys()];
    final stateBefore = [await a.state(), await b.state()];
    expect(
      tombsBefore[1],
      isNotEmpty,
      reason: 'the scenario must offer tombstones to refuse',
    );

    final plan = await _plan(a, b, mine: false);
    expect(plan.collections.deletes, isEmpty);
    expect(plan.collections.learned, isEmpty);
    expect(plan.collections.tables.isEmpty, isTrue);
    expect(plan.collections.settings, isEmpty);

    for (var r = 0; r < 3; r++) {
      await _pull(a, b, mine: false);
      await _pull(b, a, mine: false);
    }
    expect(
      await a.tombstoneKeys(),
      tombsBefore[0],
      reason: 'a tombstone crossed to a',
    );
    expect(
      await b.tombstoneKeys(),
      tombsBefore[1],
      reason: 'a tombstone crossed to b',
    );
    final after = [await a.state(), await b.state()];
    // Playlists are added both ways, and nothing is lost on either side; no collection, text, listen or setting moves.
    expect(after[0].contains('PB2'), isTrue);
    expect(after[1].contains('PA'), isTrue);
    String section(String s, String name) =>
        RegExp('$name=(\\[.*?\\]|\\{.*?\\})').firstMatch(s)!.group(1)!;
    for (final k in [
      'FAV',
      'SAVED',
      'HEART',
      'TEXT',
      'PLAYS',
      'SET',
    ]) {
      for (var i = 0; i < 2; i++) {
        expect(
          section(after[i], k),
          section(stateBefore[i], k),
          reason: '$k moved on dev$i with a non-mine device',
        );
      }
    }
    for (var i = 0; i < 2; i++) {
      final lost = RegExp(r'\w{8}-\w{4}-\w{4}-\w{4}-\w{12}')
          .allMatches(stateBefore[i])
          .map((m) => m.group(0))
          .toSet()
          .difference(
            RegExp(r'\w{8}-\w{4}-\w{4}-\w{4}-\w{12}')
                .allMatches(after[i])
                .map((m) => m.group(0))
                .toSet(),
          );
      expect(lost, isEmpty, reason: 'a playlist disappeared from dev$i');
    }
    expect([await a.library(), await b.library()], libraryBefore);
    for (final d in [a, b]) {
      for (final n in ['a', 'b', 'c']) {
        expect(File(p.join(d.root, '$n.mp3')).existsSync(), isTrue);
      }
    }
  });

  test('three devices, A-B and B-C «mine» (the playlist reaches C through B): a tombstone B learned from A keeps the playlist from coming back from C', () async {
    late String uuid;
    await a.at(() async {
      final pa = await a.playlists.create('PA');
      await a.playlists.addTracks(pa, [await a.id('a')]);
      uuid = await a.playlistId('PA');
    });
    // C had the playlist from an earlier sync with A; B never had it.
    await _pull(c, a);
    expect(await c.state(), contains(uuid));
    await a.at(() async => a.playlists.delete(await a.playlistRow('PA')));

    // B learns the deletion from A: it has nothing to delete, so only the tombstone is kept.
    final plan = await _plan(b, a, mine: true);
    expect(plan.collections.learned.single.key, uuid);
    await _pull(b, a);
    expect(await b.state(), isNot(contains(uuid)));
    expect((await b.tombstoneKeys()).single, startsWith('playlist/$uuid@'));

    // B reads C: the playlist there is older than the tombstone, so it is not added back.
    final fromC = await _plan(b, c, mine: true);
    expect(fromC.toWrite, isEmpty, reason: 'the playlist came back from C');
    await _pull(b, c);
    expect(await b.state(), isNot(contains(uuid)));

    // C reads B and the deletion reaches it; then everything is quiet.
    await _pull(c, b);
    expect(await c.state(), isNot(contains(uuid)));
    for (final (x, y) in [(a, b), (b, a), (b, c), (c, b)]) {
      expect((await _plan(x, y, mine: true)).isEmpty, isTrue, reason: 'dev${x.i}<-dev${y.i}');
    }
    expect(await a.state(), await c.state());
  });

  test('one sync over the real routes: playlists, one collections request, the texts, then only the settings the user picked', () async {
    final ids = Directory(p.join(dir.path, 'ids'));
    final idA = await DeviceIdentity.loadOrCreate(Directory(p.join(ids.path, 'a')));
    final idB = await DeviceIdentity.loadOrCreate(Directory(p.join(ids.path, 'b')));
    await b.at(() async {
      final pb = await b.playlists.create('PB');
      await b.playlists.addTracks(pb, [await b.id('b'), await b.id('c')]);
      await b.favorites.toggle('album', 'art|alb1');
      await b.save(_s3);
      await b.setLyrics('b', 'lyrics of b');
      await b.play('b', 2000);
    });
    b.settings = b.settings.copyWith(theme: 'oled', accent: 'rosso');
    final node = OfferNode(
      OfferService(deviceId: 'b', deviceName: 'B', allowLoopback: true),
      allowLoopback: true,
      identity: idB,
      secureRoutes: {
        '/sync': buildSyncRouter(
          export: b.sync.export,
          exportFavorites: b.sync.favorites,
          exportStreams: b.sync.streams,
          exportTombstones: b.sync.tombstones,
          exportSettings: () async => syncedSettings(b.settings),
          exportPlays: b.sync.plays,
          exportExcluded: b.sync.excluded,
          exportTrims: b.sync.trims,
          exportTexts: b.sync.texts,
          isTrusted: (fp) => fp == idA.fingerprint,
          isMine: (fp) => fp == idA.fingerprint,
          onWant: (host, fp, req) async => 0,
        ).call,
      },
    );
    await node.start();
    addTearDown(node.stop);

    // What ShareHub.planPlaylistSync does, step by step.
    _current = a.i;
    final client = SyncClient(LanClient(identity: idA));
    final remote = await client.playlists('127.0.0.1', node.tlsPort!, pin: idB.fingerprint);
    final resolver = await a.sync.resolver();
    final side = await client.collections('127.0.0.1', node.tlsPort!,
        pin: idB.fingerprint, mine: true, keepTexts: (page) => a.sync.newTexts(page, resolver));
    final plan = await a.sync.plan(remote, side,
        resolver: resolver, settings: syncedSettings(a.settings), mine: true, history: true);
    expect(plan.toAdd.single.remote.name, 'PB');
    expect(plan.collections.favoriteAdds.single.key, 'art|alb1');
    expect(plan.collections.saves.single.key, 'youtube:$_s3');
    expect([for (final c in plan.collections.settings) c.key], unorderedEquals(['theme', 'accent']));

    await a.sync.apply(plan, applyCollections: true, resolver: resolver);
    // The user picks only the theme: no setting is applied by itself.
    a.settings = applySettings(a.settings, [for (final c in plan.collections.settings) if (c.key == 'theme') c]);
    final state = await a.state();
    for (final w in ['PB', 'art|alb1', 'youtube:$_s3', 'lyrics of b', 'b@2000']) {
      expect(state, contains(w));
    }
    expect(a.settings.theme, 'oled');
    expect(a.settings.accent, isNot('rosso'));

    final again = await a.sync.plan(
      await client.playlists('127.0.0.1', node.tlsPort!, pin: idB.fingerprint),
      await client.collections('127.0.0.1', node.tlsPort!,
          pin: idB.fingerprint, mine: true, keepTexts: (page) => a.sync.newTexts(page, resolver)),
      resolver: resolver,
      settings: syncedSettings(a.settings),
      mine: true,
      history: true,
    );
    expect(again.toWrite, isEmpty);
    expect([for (final c in again.collections.settings) c.key], ['accent'], reason: 'only the setting not picked is left');
    final left = again.collections;
    expect(left.additions + left.tables.texts.length, 0);
    expect(left.tables.isEmpty && left.deletes.isEmpty && left.learned.isEmpty, isTrue);
  });
}
