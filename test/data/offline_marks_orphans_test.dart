import 'package:codecore/services/shuffle_plus/shuffle_mode.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/playlist_repository.dart';
import 'package:codecore/data/repositories/smart_playlist_repository.dart';
import 'package:codecore/data/repositories/track_repository.dart';
import 'package:codecore/data/settings/settings_store.dart';
import 'package:codecore/providers/database_providers.dart';
import 'package:codecore/providers/offline_providers.dart' show pruneOrphanOfflineMarks;
import 'package:codecore/providers/playlist_delete_providers.dart';
import 'package:codecore/providers/settings_providers.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

// F-1202 (phase 190.4): a deleted playlist takes its marks with it, and a start drops the ones left behind.
void main() {
  late AppDatabase db;
  late ProviderContainer c;

  Future<void> boot(List<String> marks) async {
    SharedPreferences.setMockInitialValues({'offlinePlaylists': marks});
    db = AppDatabase(NativeDatabase.memory());
    c = ProviderContainer(overrides: [
      databaseProvider.overrideWithValue(db),
      settingsStoreProvider.overrideWithValue(await SettingsStore.open()),
    ]);
  }

  tearDown(() async {
    c.dispose();
    await db.close();
  });

  List<String> marks() => c.read(settingsProvider).offlinePlaylists;

  Future<void> track(String albumKey) => db.into(db.tracks).insert(TracksCompanion.insert(
      path: '/m/$albumKey.mp3', title: 't', albumKey: albumKey, format: 'mp3', sizeBytes: 1, mtimeMs: 1, addedAt: 1));

  test('PlaylistRef spells the saved strings', () async {
    await boot([]); // the teardown needs a database
    const n = PlaylistRef(PlaylistKind.normal, 7), s = PlaylistRef(PlaylistKind.smart, 7);
    expect([n.settingsKey, s.settingsKey], ['7', 'smart:7']);
    expect([n.offlineMark('u'), n.offlineMark(), s.offlineMark()], ['p:u', null, 's:7']);
    expect([PlaylistRef.parse('7'), PlaylistRef.parse('smart:7'), PlaylistRef.parse('x')], [n, s, null]);
    expect(PlaylistRef.albumMark('k'), 'a:k');
  });

  test('forgetPlaylist drops the sort, the shuffle and the mark of that list only', () async {
    await boot(['p:u1', 's:3', 'p:u2', 'a:k']);
    c.read(settingsProvider.notifier).update((s) => s.copyWith(
          playlistSorts: {'3': 'x', 'smart:3': 'y'},
          playlistShuffles: {'3': ShuffleMode.plus, 'smart:3': ShuffleMode.plus},
          smartMixOff: {3},
        ));
    forgetPlaylist(c.read(settingsProvider.notifier), const PlaylistRef(PlaylistKind.normal, 3), uuid: 'u1');
    var s = c.read(settingsProvider);
    expect(s.offlinePlaylists, ['s:3', 'p:u2', 'a:k']);
    expect(s.playlistSorts.keys, ['smart:3']);
    expect(s.playlistShuffles.keys, ['smart:3']);
    expect(s.smartMixOff, {3}, reason: 'a smart id equal to the normal one is another list');
    forgetPlaylist(c.read(settingsProvider.notifier), const PlaylistRef(PlaylistKind.smart, 3));
    s = c.read(settingsProvider);
    expect(s.offlinePlaylists, ['p:u2', 'a:k']);
    expect(s.smartMixOff, isEmpty);
  });

  test('start prunes the marks of deleted lists and albums, keeps the live and the unknown', () async {
    await boot([]);
    final playlists = PlaylistRepository(db);
    final id = await playlists.create('Mine');
    final uuid = (await playlists.uuidOf(id))!;
    final sid = await SmartPlaylistRepository(db, TrackRepository(db)).create(name: 'Rocky', rules: 'genere:Rock');
    await track('live album');
    c.read(settingsProvider.notifier).update((s) => s.copyWith(offlinePlaylists: [
          'p:$uuid', 's:$sid', 'a:live album', 'p:gone', 's:999', 'a:gone album', 'x:future', 's:nan',
        ]));
    await pruneOrphanOfflineMarks(c);
    expect(marks(), ['p:$uuid', 's:$sid', 'a:live album', 'x:future', 's:nan']);
  });

  test('an empty library keeps the album marks (first scan), playlists are still checked', () async {
    await boot(['a:k', 'p:gone', 's:9']);
    await pruneOrphanOfflineMarks(c);
    expect(marks(), ['a:k']);
  });

  test('an album whose files are all missing is still an album', () async {
    await boot(['a:k']);
    await track('k');
    await (db.update(db.tracks)).write(const TracksCompanion(missing: Value(true)));
    await pruneOrphanOfflineMarks(c);
    expect(marks(), ['a:k']);
  });

  test('an empty or one-character mark is kept and does not stop the prune', () async {
    await boot(['p', '', 'p:', 'a:', 's:', 'p:gone', 'a:gone album', 'a:live']);
    await track('live');
    await pruneOrphanOfflineMarks(c);
    expect(marks(), ['p', '', 'p:', 'a:', 's:', 'a:live']);
  });

  test('an album that exists only as stream| rows is present', () async {
    await boot(['a:k', 'a:gone']);
    await track('stream|k');
    await pruneOrphanOfflineMarks(c);
    expect(marks(), ['a:k']);
  });

  test('PlaylistRef reads only canonical ids; the kind is part of ==', () async {
    await boot([]);
    for (final k in ['+5', '00007', '0x10', ' 5', '5 ', '-0', '-5', 'smart:+3', 'smart: 3', 'smart:03', '5.0', '']) {
      expect(PlaylistRef.parse(k), isNull, reason: k);
    }
    for (final k in ['0', '5', 'smart:3', 'smart:0']) {
      expect(PlaylistRef.parse(k)?.settingsKey, k);
    }
    const n = PlaylistRef(PlaylistKind.normal, 3), s = PlaylistRef(PlaylistKind.smart, 3);
    expect(n == s, isFalse);
    expect({n, s}, hasLength(2));
  });

  test('a failing database never throws', () async {
    await boot(['a:k']);
    await db.close();
    await pruneOrphanOfflineMarks(c);
    expect(marks(), ['a:k']);
  });
}
