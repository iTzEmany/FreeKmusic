// Generator (task 259.1): a v1.9.2 backup zip with labels, and the same database as schema_v31.json. Synthetic data only.
// Run on tag v1.9.2 (throwaway worktree, file copied into its tool/): GEN_OUT=<dir> flutter test tool/gen_192_labels_test.dart
import 'dart:convert';
import 'dart:io';

import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/services/backup/backup_service.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('gen', () async {
    final out = Directory(Platform.environment['GEN_OUT']!)..createSync(recursive: true);
    final db = AppDatabase(NativeDatabase.memory());
    Future<void> ins(String table, Map<String, Object?> row) => db.customStatement(
        'INSERT INTO $table (${row.keys.join(',')}) VALUES (${List.filled(row.length, '?').join(',')})', row.values.toList());

    await ins('folders', {'id': 1, 'path': '/music/a', 'added_at': 1700000000000});
    Future<void> track(int id, String file, String title, String artist, String genre, {bool favorite = false}) async {
      await ins('tracks', {
        'id': id, 'path': '/music/a/$file', 'folder_id': 1, 'title': title, 'artist': artist, 'album': 'Album',
        'album_key': '${artist.toLowerCase()}|album', 'genre': genre, 'duration_ms': 180000 + id * 1000, 'format': 'mp3',
        'size_bytes': 1000 + id, 'mtime_ms': 1700000000000 + id, 'added_at': 1700000000000 + id,
        if (favorite) 'is_favorite': 1,
        if (favorite) 'favorited_at': 1700000200000,
      });
      await ins('track_genres', {'track_id': id, 'genre': genre, 'position': 0});
    }

    await track(1, 'one.mp3', 'One', 'Band A', 'Rock');
    await track(2, 'two.mp3', 'Two', 'Band A', 'Rock', favorite: true);
    await track(3, 'three.mp3', 'Three', 'Band B', 'Pop');
    await track(4, 'four.mp3', 'Four', 'Band B', 'Jazz');
    await ins('favorite_collections', {'kind': 'album', 'key': 'band a|album', 'added_at': 1700000000000});

    await ins('user_tags', {'id': 1, 'name': 'Gym', 'color': 3});
    await ins('user_tags', {'id': 2, 'name': 'Calm'});
    for (final (t, tag) in [(1, 1), (1, 2), (2, 1)]) {
      await ins('track_tags', {'track_id': t, 'tag_id': tag});
    }

    await ins('playlists', {'id': 1, 'name': 'Mine', 'created_at': 1700000000000, 'uuid': '00000000-0000-4000-8000-000000000001', 'updated_at': 1700000500000});
    await ins('playlists', {'id': 2, 'name': 'Other', 'created_at': 1700000000100, 'uuid': '00000000-0000-4000-8000-000000000002', 'updated_at': 1700000000100});
    for (final (pl, t, pos) in [(1, 1, 0), (1, 2, 1), (2, 3, 0)]) {
      await ins('playlist_tracks', {'playlist_id': pl, 'track_id': t, 'position': pos});
    }
    await ins('plays', {'id': 1, 'track_id': 1, 'played_at': 1700000100000, 'ms_played': 181000, 'context': 1, 'context_name': 'Mine'});
    await ins('plays', {'id': 2, 'track_id': 2, 'played_at': 1700000150000, 'ms_played': 5000});
    await ins('plays', {'id': 3, 'track_id': 3, 'played_at': 1700000160000, 'ms_played': 90000});
    for (final (id, name, rules) in [(1, 'With gym', 'tag:gym'), (2, 'Without gym', '-tag:gym'), (3, 'Rock only', 'genre:rock')]) {
      await ins('smart_playlists', {'id': id, 'name': name, 'rules': rules, 'created_at': 1700000000000 + id});
    }

    Future<List<Map<String, Object?>>> select(String sql) async =>
        [for (final r in await db.customSelect(sql).get()) {...r.data}];
    final schema = await select(
        "SELECT type, name, tbl_name, sql FROM sqlite_master WHERE sql IS NOT NULL AND name NOT LIKE 'sqlite_%' ORDER BY rowid");
    final rows = <String, Object>{};
    for (final s in schema.where((s) => s['type'] == 'table')) {
      final all = await select('SELECT * FROM ${s['name']} ORDER BY rowid');
      if (all.isNotEmpty) rows['${s['name']}'] = all;
    }
    final version = (await select('PRAGMA user_version')).single['user_version'];
    File(p.join(out.path, 'schema_v$version.json'))
        .writeAsStringSync('${const JsonEncoder.withIndent(' ').convert({'version': version, 'schema': schema, 'rows': rows})}\n');

    SharedPreferences.setMockInitialValues({'theme': 'oled', 'deviceId': 'dev-v31-source', 'deviceName': 'Source device'});
    await BackupService(
      db: db,
      prefs: await SharedPreferences.getInstance(),
      coversDir: Directory(p.join(out.path, 'covers-src'))..createSync(),
      downloadsFile: File(p.join(out.path, 'none.json')),
      deviceId: 'dev-v31-source',
      platform: 'linux',
      now: () => DateTime.utc(2024, 1, 15),
    ).createBackup(p.join(out.path, 'v31_labels_backup.zip'));
    await db.close();
  });
}
