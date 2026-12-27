import 'dart:io';

import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/smart_playlist_repository.dart';
import 'package:codecore/data/repositories/track_repository.dart';
import 'package:codecore/services/backup/restore_service.dart';
import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/file_db.dart';
import '../../support/temp_dir.dart';

// Task 259.2: a 1.9.2 backup with labels (tool/fixture_generators/gen_192_labels_test.dart, run on the tag) restored
// and merged. Two groups: what the labels removal must never change, and the labels themselves (flipped by 260).
final _zip = File('test/fixtures/backup/v31_labels_backup.zip');

const _labelTables = "SELECT name FROM sqlite_master WHERE name IN ('user_tags', 'track_tags')";

/// Opening a smart playlist runs its saved rules: it must not fail on a `tag:` one.
Future<void> _opensEverySmartPlaylist(AppDatabase db) async {
  final smart = SmartPlaylistRepository(db, TrackRepository(db));
  for (final s in await db.select(db.smartPlaylists).get()) {
    await smart.watchTracks(s).first;
  }
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late Directory dir;
  setUp(() {
    dir = tempDir('labels_');
    SharedPreferences.setMockInitialValues({'deviceId': 'this-device'});
  });

  Future<AppDatabase> replace([File? zip]) async {
    final prefs = await SharedPreferences.getInstance();
    final staging = Directory(p.join(dir.path, 'restore'));
    await stageFullRestore(zip ?? _zip, staging);
    final dbFile = File(p.join(dir.path, 'codecore.sqlite'));
    expect(
      await applyPendingRestore(dbFile: dbFile, staging: staging, prefs: prefs, coversDir: Directory(p.join(dir.path, 'covers')), schemaVersion: kSchemaVersion),
      isTrue,
    );
    final db = fileDb(dbFile);
    addTearDown(db.close);
    return db;
  }

  /// A library with the backup's four files elsewhere, plus a favourite and a listen the backup does not have.
  Future<AppDatabase> merge([File? zip, List<(String, String, String, int)>? library]) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    for (final (path, title, artist, ms) in library ??
        const [
          ('/other/one.mp3', 'One', 'Band A', 181000),
          ('/other/two.mp3', 'Two', 'Band A', 182000),
          ('/other/three.mp3', 'Three', 'Band B', 183000),
          ('/other/four.mp3', 'Four', 'Band B', 184000),
        ]) {
      await db.into(db.tracks).insert(TracksCompanion.insert(
          path: path, title: title, artist: Value(artist), albumKey: 'k', format: 'mp3', sizeBytes: 1, mtimeMs: 1,
          addedAt: 1, durationMs: Value(ms), isFavorite: Value(title == 'Four')));
    }
    await db.into(db.plays).insert(PlaysCompanion.insert(trackId: 4, playedAt: 7));
    await mergeBackup(zip ?? _zip, db, Directory(p.join(dir.path, 'covers')), prefs: await SharedPreferences.getInstance());
    return db;
  }

  Future<List<String>> lines(AppDatabase db, String sql) async =>
      [for (final r in await db.customSelect(sql).get()) r.data.values.join('|')];

  const trackSql = 'SELECT title, artist, is_favorite FROM tracks ORDER BY id';
  const itemSql = 'SELECT p.name, t.title FROM playlist_tracks pt JOIN playlists p ON p.id = pt.playlist_id '
      'JOIN tracks t ON t.id = pt.track_id ORDER BY p.name, pt.position';
  const playSql = 'SELECT t.title, x.played_at, x.ms_played FROM plays x JOIN tracks t ON t.id = x.track_id ORDER BY x.played_at';
  const favSql = 'SELECT kind, "key" FROM favorite_collections ORDER BY kind, "key"';
  /// Every preference, `lastSeenVersion` aside (it is the running app's, not the backup's).
  Future<List<String>> prefLines() async {
    final prefs = await SharedPreferences.getInstance();
    return [for (final k in prefs.getKeys().toList()..sort()) if (k != 'lastSeenVersion') '$k=${prefs.get(k)}'];
  }

  const backupPlays = ['One|1700000100000|181000', 'Two|1700000150000|5000', 'Three|1700000160000|90000'];

  test('the backup says schema 31', () async {
    final plan = await inspectBackup(_zip, deviceId: 'x', schemaVersion: kSchemaVersion);
    expect((plan.schemaVersion, plan.trackCount, plan.playlistCount, plan.appVersion), (31, 4, 2, '1.9.2'));
  });

  group('tracks, playlists, listens and favourites', () {
    test('Sostituisci brings them back as they were', () async {
      final db = await replace();
      expect(await lines(db, trackSql), ['One|Band A|0', 'Two|Band A|1', 'Three|Band B|0', 'Four|Band B|0']);
      expect(await lines(db, itemSql), ['Mine|One', 'Mine|Two', 'Other|Three']);
      expect(await lines(db, playSql), backupPlays);
      expect(await lines(db, favSql), ['album|band a|album']);
      expect(await lines(db, "SELECT name FROM smart_playlists WHERE rules = 'genre:rock'"), ['Rock only']);
    });

    test('Unisci adds them and takes nothing away', () async {
      final db = await merge();
      expect(await lines(db, trackSql), ['One|Band A|0', 'Two|Band A|1', 'Three|Band B|0', 'Four|Band B|1']);
      expect(await lines(db, itemSql), ['Mine|One', 'Mine|Two', 'Other|Three']);
      expect(await lines(db, playSql), ['Four|7|0', ...backupPlays]);
      expect(await lines(db, favSql), ['album|band a|album']);
      expect(await lines(db, "SELECT name FROM smart_playlists WHERE rules = 'genre:rock'"), ['Rock only']);
    });
  });

  // 260.5: what an old backup brings, row by row, and the settings it leaves.
  group('what arrives', () {
    const smartSql = 'SELECT name, rules, sort, limit_count FROM smart_playlists ORDER BY name';
    const listSql = 'SELECT name FROM playlists ORDER BY name';
    const podcastSql = 'SELECT feed_url, title, followed FROM podcasts ORDER BY feed_url';
    const episodeSql = 'SELECT guid, played, played_at FROM podcast_episodes ORDER BY guid';
    const podcasts = ['https://example.invalid/feed.xml|Pod|1', 'ytm:PL000|Unfollowed|0'];
    const episodes = ['g1|1|1700000400000', 'g2|0|null'];
    final v14 = File('test/fixtures/backup/v14_backup.zip');
    final v28 = File('test/fixtures/backup/v28_backup.zip');

    test('v14, Sostituisci', () async {
      final db = await replace(v14);
      expect(await lines(db, trackSql), [
        'Bohemian Rhapsody|Queen|0', 'No One Knows|Queens of the Stone Age|0', 'Time|Pink Floyd|0', 'Seven Seas of Rhye|Queen|0',
      ]);
      expect(await lines(db, itemSql), ['Mix|Time', 'Mix|Bohemian Rhapsody', 'Mix|No One Knows']);
      expect(await lines(db, smartSql), ['Regina|artista:Queen anno>1970|title|10']);
      expect(await prefLines(), ['crossfadeSeconds=4', 'deviceId=this-device', 'jamNames=[Anna, Luca]', 'shuffleKeepRatio=0.5', 'smartAdd=true', 'theme=oled']);
    });

    test('v14, Unisci: only the smart playlist, it has no user data', () async {
      final db = await merge(v14);
      expect(await lines(db, smartSql), ['Regina|artista:Queen anno>1970|title|10']);
      expect(await prefLines(), ['crossfadeSeconds=4', 'deviceId=this-device', 'jamNames=[Anna, Luca]', 'shuffleKeepRatio=0.5', 'smartAdd=true', 'theme=oled']);
    });

    test('v28, Sostituisci', () async {
      final db = await replace(v28);
      expect(await lines(db, trackSql), [
        'One|Band A|0', 'Due èà|Band A|1', 'Three|Band B|0', 'Four|null|0', 'Shadow|Band C|0', 'Saved stream|Band C|1', 'Episode 1|null|0',
      ]);
      expect(await lines(db, itemSql), ['Mine|One', 'Mine|Due èà', 'Mine|Shadow']);
      expect(await lines(db, listSql), ['Empty', 'Mine']);
      expect(await lines(db, playSql), ['One|1700000100000|200000', 'Due èà|1700000150000|5000']);
      expect(await lines(db, favSql), ['album|band a|first']);
      expect(await lines(db, smartSql), ['Rocky|{"all":[]}|title|50']);
      expect(await lines(db, podcastSql), podcasts);
      expect(await lines(db, episodeSql), episodes);
      expect(await prefLines(), [
        'accent=rosso', 'crossfadeSeconds=4', 'deviceId=this-device', 'handWrittenLyrics=[2]', 'lastContextKind=1',
        'lastContextName=Mine', 'lastIndex=1', 'lastListKey=all', 'lastPositionMs=1234', 'lastQueueIds=[1, 2, 3]',
        'lastQueueUser=0', 'manualRomanization={"2":"la la"}', 'mobileData=false', 'mobileData.enrich=false', 'mobileData.migrated=true', 'mobileData.prefetch=false',
      'mobileData.releases=true', 'mobileData.suggestions=false',
        'notDuplicates=[1,2]', 'offlinePlaylists=[s:1, p:00000000-0000-4000-8000-000000000001]',
        'playlistShuffles={"1":"plus","smart:1":"shuffle"}', 'playlistSorts={"1":"alpha:asc"}', 'repeat=all',
        'reviewChecked=[4]', 'reviewDismissed=[3]', 'shuffle=true', 'smartMixOff=[1]', 'theme=oled', 'unsyncedLyrics=[1]',
        'volume=0.7',
      ]);
    });

    test('v28, Unisci', () async {
      // The same two files as the backup, so its playlist and listens find them.
      final db = await merge(v28, const [('/music/a/one.mp3', 'One', 'Band A', 200000), ('/music/a/two.mp3', 'Due èà', 'Band A', 0),
        ('/other/three.mp3', 'Three', 'Band B', 183000), ('/other/four.mp3', 'Four', 'Band B', 184000),
      ]);
      expect(await lines(db, trackSql), ['One|Band A|0', 'Due èà|Band A|1', 'Three|Band B|0', 'Four|Band B|1']);
      expect(await lines(db, itemSql), ['Mine|One', 'Mine|Due èà']);
      expect(await lines(db, listSql), ['Empty', 'Mine']);
      expect(await lines(db, playSql), ['Four|7|0', 'One|1700000100000|200000', 'Due èà|1700000150000|5000']);
      expect(await lines(db, favSql), ['album|band a|first']);
      expect(await lines(db, smartSql), ['Rocky|{"all":[]}|title|50']);
      expect(await lines(db, podcastSql), podcasts);
      expect(await lines(db, episodeSql), episodes);
      expect(await prefLines(), [
        'accent=rosso', 'crossfadeSeconds=4', 'deviceId=this-device', 'mobileData=false', 'mobileData.enrich=false', 'mobileData.migrated=true', 'mobileData.prefetch=false',
      'mobileData.releases=true', 'mobileData.suggestions=false',
        'offlinePlaylists=[p:00000000-0000-4000-8000-000000000001]', 'repeat=all', 'shuffle=true', 'theme=oled', 'volume=0.7',
      ]);
    });

    for (final (name, load) in [('Sostituisci', replace), ('Unisci', merge)]) {
      test('v31, $name: settings', () async {
        await load();
        expect(await prefLines(), ['deviceId=this-device', 'theme=oled']);
      });
    }
  });

  // F-1871: the label tables are gone, an old backup still restores and merges.
  group('labels', () {
    const ruleSql = "SELECT name, rules FROM smart_playlists WHERE rules LIKE '%tag:%' ORDER BY name";

    for (final (name, load) in [('Sostituisci', replace), ('Unisci', merge)]) {
      test('$name leaves the labels out, the label rules come in and open', () async {
        final db = await load();
        expect(await lines(db, _labelTables), isEmpty);
        expect(await lines(db, ruleSql), ['With gym|tag:gym', 'Without gym|-tag:gym']);
        await _opensEverySmartPlaylist(db);
      });
    }

    for (final old in ['v14_backup', 'v28_backup']) {
      for (final (name, load) in [('Sostituisci', replace), ('Unisci', merge)]) {
        test('$old, $name: no label tables, every smart playlist opens', () async {
          final db = await load(File('test/fixtures/backup/$old.zip'));
          expect(await lines(db, _labelTables), isEmpty);
          expect(await lines(db, 'SELECT title FROM tracks'), isNotEmpty);
          await _opensEverySmartPlaylist(db);
        });
      }
    }
  });
}
