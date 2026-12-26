import 'dart:io';

import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/services/backup/restore_service.dart';
import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/temp_dir.dart';

// Task 259.2: a 1.9.2 backup with labels (tool/fixture_generators/gen_192_labels_test.dart, run on the tag) restored
// and merged. Two groups: what the labels removal must never change, and the labels themselves (flipped by 260).
final _zip = File('test/fixtures/backup/v31_labels_backup.zip');

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late Directory dir;
  setUp(() {
    dir = tempDir('labels_');
    SharedPreferences.setMockInitialValues({'deviceId': 'this-device'});
  });

  Future<AppDatabase> replace() async {
    final prefs = await SharedPreferences.getInstance();
    final staging = Directory(p.join(dir.path, 'restore'));
    await stageFullRestore(_zip, staging);
    final dbFile = File(p.join(dir.path, 'codecore.sqlite'));
    expect(
      await applyPendingRestore(dbFile: dbFile, staging: staging, prefs: prefs, coversDir: Directory(p.join(dir.path, 'covers')), schemaVersion: kSchemaVersion),
      isTrue,
    );
    final db = AppDatabase(NativeDatabase(dbFile));
    addTearDown(db.close);
    return db;
  }

  /// A library with the backup's four files elsewhere, plus a favourite and a listen the backup does not have.
  Future<AppDatabase> merge() async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    var id = 0;
    for (final (file, title, artist) in [('one', 'One', 'Band A'), ('two', 'Two', 'Band A'), ('three', 'Three', 'Band B'), ('four', 'Four', 'Band B')]) {
      id++;
      await db.into(db.tracks).insert(TracksCompanion.insert(
          path: '/other/$file.mp3', title: title, artist: Value(artist), albumKey: 'k', format: 'mp3', sizeBytes: 1, mtimeMs: 1,
          addedAt: 1, durationMs: Value(180000 + id * 1000), isFavorite: Value(title == 'Four')));
    }
    await db.into(db.plays).insert(PlaysCompanion.insert(trackId: 4, playedAt: 7));
    await mergeBackup(_zip, db, Directory(p.join(dir.path, 'covers')), prefs: await SharedPreferences.getInstance());
    return db;
  }

  Future<List<String>> lines(AppDatabase db, String sql) async =>
      [for (final r in await db.customSelect(sql).get()) r.data.values.join('|')];

  const trackSql = 'SELECT title, artist, is_favorite FROM tracks ORDER BY id';
  const itemSql = 'SELECT p.name, t.title FROM playlist_tracks pt JOIN playlists p ON p.id = pt.playlist_id '
      'JOIN tracks t ON t.id = pt.track_id ORDER BY p.name, pt.position';
  const playSql = 'SELECT t.title, x.played_at, x.ms_played FROM plays x JOIN tracks t ON t.id = x.track_id ORDER BY x.played_at';
  const favSql = 'SELECT kind, "key" FROM favorite_collections ORDER BY kind, "key"';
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

  // Flipped by F-1871 (fase 260)
  group('labels', () {
    const tagSql = 'SELECT name, color FROM user_tags ORDER BY name';
    const taggedSql = 'SELECT t.title, u.name FROM track_tags x JOIN tracks t ON t.id = x.track_id '
        'JOIN user_tags u ON u.id = x.tag_id ORDER BY t.title, u.name';
    const ruleSql = "SELECT name, rules FROM smart_playlists WHERE rules LIKE '%tag:%' ORDER BY name";

    for (final (name, load) in [('Sostituisci', replace), ('Unisci', merge)]) {
      test('$name keeps labels, links and label rules', () async {
        final db = await load();
        expect(await lines(db, tagSql), ['Calm|null', 'Gym|3']);
        expect(await lines(db, taggedSql), ['One|Calm', 'One|Gym', 'Two|Gym']);
        expect(await lines(db, ruleSql), ['With gym|tag:gym', 'Without gym|-tag:gym']);
      });
    }
  });
}
