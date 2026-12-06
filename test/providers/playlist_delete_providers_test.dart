import 'package:codecore/services/shuffle_plus/shuffle_mode.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/playlist_repository.dart';
import 'package:codecore/data/repositories/smart_playlist_repository.dart';
import 'package:codecore/data/repositories/sync_tombstone_repository.dart';
import 'package:codecore/data/repositories/track_repository.dart';
import 'package:codecore/data/db/tables.dart' show TombstoneKind;
import 'package:codecore/data/settings/settings_store.dart';
import 'package:codecore/providers/database_providers.dart';
import 'package:codecore/providers/playlist_delete_providers.dart';
import 'package:codecore/providers/settings_providers.dart';
import 'package:codecore/providers/smart_playlist_providers.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _delay = Duration(milliseconds: 150);
Future<void> _wait([Duration d = const Duration(milliseconds: 400)]) => Future<void>.delayed(d);

void main() {
  late AppDatabase db;
  late PlaylistRepository repo;
  late ProviderContainer c;

  Future<int> playlist(String name) async {
    final id = await repo.create(name);
    final t = await db.into(db.tracks).insert(TracksCompanion.insert(
        path: '/m/$name.mp3', title: name, albumKey: 'k', format: 'mp3', sizeBytes: 1, mtimeMs: 1, addedAt: 1));
    await repo.addTracks(id, [t]);
    return id;
  }

  Future<String?> uuid(int id) => repo.uuidOf(id);
  Future<int?> tomb(String? u) => SyncTombstoneRepository(db).deletedAt(TombstoneKind.playlist, u!);
  Future<int> rows() async => (await db.select(db.playlists).get()).length;
  PendingPlaylistDeletes pending() => c.read(pendingPlaylistDeletesProvider.notifier);

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase(NativeDatabase.memory());
    repo = PlaylistRepository(db);
    c = ProviderContainer(overrides: [
      databaseProvider.overrideWithValue(db),
      settingsStoreProvider.overrideWithValue(await SettingsStore.open()),
      playlistDeleteDelayProvider.overrideWithValue(_delay),
    ]);
  });
  tearDown(() async {
    c.dispose();
    await db.close();
  });

  test('request writes nothing and hides the playlist from the list', () async {
    final id = await playlist('Rock');
    final u = await uuid(id);
    c.listen(playlistsProvider, (_, _) {});
    await _wait(const Duration(milliseconds: 50));
    expect(c.read(playlistsProvider).value, hasLength(1));
    pending().request(PlaylistRef(PlaylistKind.normal, id));
    await _wait(const Duration(milliseconds: 50));
    expect(c.read(playlistsProvider).value, isEmpty);
    expect(await rows(), 1);
    expect(await tomb(u), isNull);
  });

  test('undo before the end: same row, no tombstone, even after the delay', () async {
    final id = await playlist('Rock');
    final before = (await db.select(db.playlists).get()).single;
    pending().request(PlaylistRef(PlaylistKind.normal, id));
    pending().undo(PlaylistRef(PlaylistKind.normal, id));
    await _wait();
    expect((await db.select(db.playlists).get()).single, before);
    expect(await tomb(before.uuid), isNull);
    expect(c.read(pendingPlaylistDeletesProvider), isEmpty);
  });

  test('at the end: one delete, tombstone written, saved settings of that playlist dropped', () async {
    final id = await playlist('Rock');
    final other = await playlist('Pop');
    final u = await uuid(id);
    c.read(settingsProvider.notifier).update((s) => s.copyWith(
        playlistSorts: {'$id': 'title', '$other': 'title'}, playlistShuffles: {'$id': ShuffleMode.plus, 'smart:$id': ShuffleMode.shuffle},
        offlinePlaylists: ['p:$u', 's:$id', 'p:other']));
    pending().request(PlaylistRef(PlaylistKind.normal, id));
    await _wait();
    expect(await rows(), 1);
    expect(await tomb(u), isNotNull);
    expect(c.read(settingsProvider).playlistSorts, {'$other': 'title'});
    expect(c.read(settingsProvider).playlistShuffles, {'smart:$id': ShuffleMode.shuffle});
    expect(c.read(settingsProvider).offlinePlaylists, ['s:$id', 'p:other'], reason: 'its Offline mark goes, the smart list of the same id keeps its own');
    expect(c.read(pendingPlaylistDeletesProvider), isEmpty);
  });

  test('two playlists are independent: one undone, the other deleted', () async {
    final a = await playlist('A');
    final b = await playlist('B');
    pending().request(PlaylistRef(PlaylistKind.normal, a));
    pending().request(PlaylistRef(PlaylistKind.normal, b));
    pending().undo(PlaylistRef(PlaylistKind.normal, a));
    await _wait();
    final left = await db.select(db.playlists).get();
    expect(left.map((p) => p.id), [a]);
  });

  test('container disposed before the end: the row stays (D-785)', () async {
    final id = await playlist('Rock');
    pending().request(PlaylistRef(PlaylistKind.normal, id));
    c.dispose();
    await _wait();
    expect(await rows(), 1);
    expect(await tomb(await uuid(id)), isNull);
    // tearDown disposes again: harmless
  });

  test('a smart playlist is hidden then deleted at the end, with its settings', () async {
    final smart = SmartPlaylistRepository(db, TrackRepository(db));
    final id = await smart.create(name: 'Via', rules: '', sort: SmartSort.title, limit: null);
    c.read(settingsProvider.notifier).update((s) => s.copyWith(smartMixOff: {id, id + 1}, playlistShuffles: {'smart:$id': ShuffleMode.plus}, offlinePlaylists: ['s:$id', 's:${id + 1}']));
    c.listen(smartPlaylistsProvider, (_, _) {});
    pending().request(PlaylistRef(PlaylistKind.smart, id));
    await _wait(const Duration(milliseconds: 50));
    expect(c.read(smartPlaylistsProvider).value, isEmpty);
    expect(await smart.getAll(), hasLength(1));
    await _wait();
    expect(await smart.getAll(), isEmpty);
    expect(c.read(settingsProvider).smartMixOff, {id + 1});
    expect(c.read(settingsProvider).offlinePlaylists, ['s:${id + 1}']);
    expect(c.read(settingsProvider).playlistShuffles, isEmpty);
  });

  test('undo is a no-op (false) once the delete went through; true while pending', () async {
    final a = await playlist('A');
    final b = await playlist('B');
    pending().request(PlaylistRef(PlaylistKind.normal, a));
    pending().request(PlaylistRef(PlaylistKind.normal, b));
    expect(pending().undo(PlaylistRef(PlaylistKind.normal, b)), isTrue);
    await _wait();
    expect(pending().undo(PlaylistRef(PlaylistKind.normal, a)), isFalse);
    expect(await rows(), 1);
  });

  test('commit deletes at once, and only when pending', () async {
    final a = await playlist('A');
    await pending().commit(PlaylistRef(PlaylistKind.normal, a));
    expect(await rows(), 1, reason: 'not pending: nothing happens');
    pending().request(PlaylistRef(PlaylistKind.normal, a));
    await pending().commit(PlaylistRef(PlaylistKind.normal, a));
    expect(await rows(), 0);
  });
}
