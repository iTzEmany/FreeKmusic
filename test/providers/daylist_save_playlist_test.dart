import 'dart:io';

import 'package:codecore/core/daylist/daylist_slots.dart';
import 'package:codecore/core/online/yt_types.dart' show YtResult;
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/playlist_repository.dart';
import 'package:codecore/providers/daylist_providers.dart';
import 'package:codecore/providers/daylist_save_provider.dart';
import 'package:codecore/providers/database_providers.dart';
import 'package:codecore/providers/dislike_store_provider.dart';
import 'package:codecore/services/daylist/daylist_builder.dart';
import 'package:codecore/services/shuffle_plus/dislike_store.dart';
import 'package:codecore/services/shuffle_plus/suggestion_pool.dart' show SuggestionCandidate;
import 'package:codecore/services/online/catalog/ytm_radio_parser.dart' show RadioKind;
import 'package:drift/drift.dart' show OrderingTerm, Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import '../support/temp_dir.dart';

YtResult _yt(String id) => YtResult(
  id: id,
  title: 'Online $id',
  channel: 'Ch',
  artists: const ['Band'],
  duration: const Duration(seconds: 90),
);

SuggestionCandidate _sug(String id) => SuggestionCandidate(_yt(id), 's', RadioKind.song);

class _Failing extends PlaylistRepository {
  _Failing(super.db);
  @override
  Future<int> createWithStreams(String base, List<int> trackIds) => throw StateError('boom');
}

void main() {
  late AppDatabase db;
  late ProviderContainer c;
  late DislikeStore dislikes;
  late List<Track> own;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final dir = tempDir();
    final f = File(p.join(dir.path, 'dislikes.json'));
    dislikes = DislikeStore(file: () async => f, writeDelay: Duration.zero);
    for (var i = 0; i < 2; i++) {
      await db.into(db.tracks).insert(TracksCompanion.insert(
        path: '/m/$i.mp3',
        title: 'Song $i',
        albumKey: 'k',
        format: 'mp3',
        sizeBytes: 1,
        mtimeMs: 1,
        addedAt: 1,
        artist: const Value('Band'),
      ));
    }
    own = await db.select(db.tracks).get();
    c = ProviderContainer(overrides: [
      databaseProvider.overrideWithValue(db),
      dislikeStoreProvider.overrideWithValue(dislikes),
    ]);
    addTearDown(c.dispose);
  });

  DaylistState state(List<DaylistItem> items) => DaylistState(
    result: DaylistResult(slotIndex: 3, items: items, genres: const [], tooFew: false),
    slot: DaylistConfig.defaults().slots[3],
    slotIndex: 3,
    nextChange: DateTime(2026, 12, 15, 18),
  );

  Future<List<int>> ids(int playlistId) async =>
      (await (db.select(db.playlistTracks)
                ..where((t) => t.playlistId.equals(playlistId))
                ..orderBy([(t) => OrderingTerm.asc(t.position)]))
              .get())
          .map((r) => r.trackId)
          .toList();

  Future<int> idOf(String videoId) async =>
      (await c.read(streamRowRepositoryProvider).ensureStreamRow(_yt(videoId)));

  test('own ids and shadow rows of the suggested, in order, blocked ones left out', () async {
    await dislikes.load();
    dislikes.blockTrack(const DislikedTrack(videoId: 'bad', title: 't', artist: 'a'));
    final d = state([
      DaylistItem.own(own[0]),
      DaylistItem.suggested(_sug('s1')),
      DaylistItem.suggested(_sug('bad')),
      DaylistItem.own(own[1]),
    ]);
    final pl = await c.read(daylistSaveProvider).save(d, 'Pomeriggio, 15 dic');
    expect(pl!.name, 'Pomeriggio, 15 dic');
    expect(await ids(pl.id), [own[0].id, await idOf('s1'), own[1].id]);
    final rows = await db.select(db.tracks).get();
    expect(rows.where((t) => t.path.contains('bad')), isEmpty);
  });

  test('a suggested song that already has a row is reused; a second save gets a free name', () async {
    final existing = await idOf('s1');
    final d = state([DaylistItem.suggested(_sug('s1')), DaylistItem.own(own[0])]);
    final a = await c.read(daylistSaveProvider).save(d, 'Mix');
    final b = await c.read(daylistSaveProvider).save(d, 'Mix');
    expect(await ids(a!.id), [existing, own[0].id]);
    expect(await ids(b!.id), [existing, own[0].id]);
    expect(b.name, 'Mix (2)');
    final streams = (await db.select(db.tracks).get()).where((t) => t.kind == 2);
    expect(streams, hasLength(1));
  });

  test('a deleted own song is skipped, the rest is saved', () async {
    final gone = own[0];
    await (db.delete(db.tracks)..where((t) => t.id.equals(gone.id))).go();
    final d = state([DaylistItem.own(gone), DaylistItem.suggested(_sug('s1')), DaylistItem.own(own[1])]);
    final pl = await c.read(daylistSaveProvider).save(d, 'Mix');
    expect(await ids(pl!.id), [await idOf('s1'), own[1].id]);
  });

  test('a failing repository gives null, nothing is saved', () async {
    final failing = ProviderContainer(overrides: [
      databaseProvider.overrideWithValue(db),
      dislikeStoreProvider.overrideWithValue(dislikes),
      playlistRepositoryProvider.overrideWithValue(_Failing(db)),
    ]);
    addTearDown(failing.dispose);
    final pl = await failing.read(daylistSaveProvider).save(state([DaylistItem.own(own[0])]), 'Mix');
    expect(pl, isNull);
    expect(await db.select(db.playlists).get(), isEmpty);
  });

  test('nothing left to save makes no playlist', () async {
    await dislikes.load();
    dislikes.blockTrack(const DislikedTrack(videoId: 'bad', title: 't', artist: 'a'));
    final pl = await c.read(daylistSaveProvider).save(state([DaylistItem.suggested(_sug('bad'))]), 'X');
    expect(pl, isNull);
    expect(await db.select(db.playlists).get(), isEmpty);
  });
}
