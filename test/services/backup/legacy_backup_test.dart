import 'dart:convert';
import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/track_repository.dart';
import 'package:codecore/services/library/rules/rule_parser.dart';
import 'package:codecore/services/backup/restore_service.dart';
import 'package:drift/drift.dart' show OrderingTerm;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;

// Characterization (phase 87.1): a backup written by the app at schema 14
// (the one before the current 15, so also «the penultimate») still restores
// whole. The fixture holds 4 tracks, the playlist «Mix» ordered Time, Bohemian
// Rhapsody, No One Knows, a smart playlist, a followed artist and some settings.
final _fixture = File('test/fixtures/backup/v14_backup.zip');

void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('lb'));
  tearDown(() => dir.deleteSync(recursive: true));

  test('the manifest of a v14 backup is read and accepted by this app', () async {
    final plan = await inspectBackup(_fixture, deviceId: 'old-phone', schemaVersion: kSchemaVersion);
    expect((plan.schemaVersion, plan.trackCount, plan.playlistCount, plan.sameDevice), (14, 4, 1, true));
  });

  test('a full restore of a v14 backup keeps playlists, order, smart rules, followed artists and settings', () async {
    final dbFile = File(p.join(dir.path, 'codecore.sqlite'));
    final staging = Directory(p.join(dir.path, 'restore'));
    SharedPreferences.setMockInitialValues({'deviceId': 'this-device'});
    final prefs = await SharedPreferences.getInstance();
    await stageFullRestore(_fixture, staging);
    expect(
        await applyPendingRestore(
            dbFile: dbFile, staging: staging, prefs: prefs, coversDir: Directory(p.join(dir.path, 'covers')),
            schemaVersion: kSchemaVersion),
        isTrue);

    // The synthetic fixture registers no folder; a real one always has the folder its tracks were scanned from.
    // Without it v29 would hide the tracks (F-304): the folder row lets the v29 step adopt them.
    sqlite.sqlite3.open(dbFile.path)
      ..execute("INSERT INTO folders (path, added_at) VALUES ('/music', 1)")
      ..close();
    final db = AppDatabase(NativeDatabase(dbFile)); // opening it runs the 14 -> current migration
    addTearDown(db.close);
    expect((await db.customSelect('PRAGMA user_version').getSingle()).data.values.first, kSchemaVersion);
    expect((await db.customSelect('SELECT COUNT(*) c FROM tracks WHERE folder_id IS NULL OR missing = 1').getSingle()).read<int>('c'), 0);

    // D-397: the tables of schema 16 start empty; the genre re-read fills them.
    expect(await db.select(db.trackGenres).get(), isEmpty);
    expect(await db.select(db.artistCountries).get(), isEmpty);
    // ...and the two of schema 17 (D-397).
    expect(await db.select(db.artistAliases).get(), isEmpty);
    expect(await db.select(db.artistNotSame).get(), isEmpty);
    // ...and the podcast source of schema 18: every podcast is an RSS one (the fixture has none, the column default says so).
    expect((await db.customSelect("SELECT dflt_value FROM pragma_table_info('podcasts') WHERE name = 'source'").getSingle()).read<String>('dflt_value'), '0');

    final playlist = (await db.select(db.playlists).getSingle());
    expect(playlist.name, 'Mix');
    final rows = await (db.select(db.playlistTracks)..orderBy([(r) => OrderingTerm.asc(r.position)])).get();
    final titles = [for (final r in rows) (await (db.select(db.tracks)..where((t) => t.id.equals(r.trackId))).getSingle()).title];
    expect(titles, ['Time', 'Bohemian Rhapsody', 'No One Knows']);

    final smart = await db.select(db.smartPlaylists).getSingle();
    expect((smart.name, smart.rules, smart.sort, smart.limitCount), ('Regina', 'artista:Queen anno>1970', 'title', 10));
    expect((await db.select(db.followedArtists).getSingle()).ytmId, 'UCqueen');
    // D-397: the stored rule still selects the same tracks (Queen and Queens of the Stone Age, after 1970).
    final selected = await TrackRepository(db).watchByRules(parseRules(smart.rules).expr).first;
    expect(selected.map((t) => t.title), unorderedEquals(['Bohemian Rhapsody', 'No One Knows']));

    expect(prefs.getString('theme'), 'oled');
    expect(prefs.getInt('crossfadeSeconds'), 4);
    expect(prefs.getDouble('shuffleKeepRatio'), 0.5);
    expect(prefs.getStringList('jamNames'), ['Anna', 'Luca']);
    expect(prefs.getBool('smartAdd'), isTrue);
    expect(prefs.getString('deviceId'), 'this-device', reason: 'device-bound keys are never restored');
  });

  Future<SharedPreferences> restoreWith(Map<String, Object> prefsBefore, File zip) async {
    SharedPreferences.setMockInitialValues({'deviceId': 'this-device', ...prefsBefore});
    final prefs = await SharedPreferences.getInstance();
    final staging = Directory(p.join(dir.path, 'restore'));
    await stageFullRestore(zip, staging);
    expect(
        await applyPendingRestore(
            dbFile: File(p.join(dir.path, 'codecore.sqlite')), staging: staging, prefs: prefs,
            coversDir: Directory(p.join(dir.path, 'covers')), schemaVersion: kSchemaVersion),
        isTrue);
    return prefs;
  }

  test('a full restore of a backup without playlistSorts drops the device ones (their ids are other playlists)', () async {
    final prefs = await restoreWith({'playlistSorts': '{"1":"title:desc"}'}, _fixture);
    expect(prefs.containsKey('playlistSorts'), isFalse);
  });

  test('a full restore of a backup without playlistShuffles drops the device ones (their ids are other playlists)', () async {
    final prefs = await restoreWith({'playlistShuffles': '{"1":"plus","smart:2":"shuffle"}'}, _fixture);
    expect(prefs.containsKey('playlistShuffles'), isFalse);
  });

  test('a full restore of a backup without smartMixOff drops the device ones (their ids are other playlists)', () async {
    final prefs = await restoreWith({'smartMixOff': ['2']}, _fixture);
    expect(prefs.containsKey('smartMixOff'), isFalse);
  });

  test('a full restore of a backup holding playlistSorts takes the backup ones', () async {
    final a = Archive();
    for (final f in ZipDecoder().decodeBytes(_fixture.readAsBytesSync()).files) {
      if (!f.isFile) continue;
      var bytes = f.content as List<int>;
      if (f.name == 'settings.json') {
        final m = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
        m['playlistSorts'] = {'t': 'string', 'v': '{"1":"year:asc"}'};
        bytes = utf8.encode(jsonEncode(m));
      }
      a.addFile(ArchiveFile.bytes(f.name, bytes));
    }
    final zip = File(p.join(dir.path, 'with-sorts.zip'))..writeAsBytesSync(ZipEncoder().encode(a));
    final prefs = await restoreWith({'playlistSorts': '{"1":"title:desc"}'}, zip);
    expect(prefs.getString('playlistSorts'), '{"1":"year:asc"}');
  });

  test('a staged database newer than this app is refused and the current one is untouched', () async {
    final dbFile = File(p.join(dir.path, 'codecore.sqlite'))..writeAsStringSync('current');
    final staging = Directory(p.join(dir.path, 'restore'));
    SharedPreferences.setMockInitialValues({'deviceId': 'this-device'});
    final prefs = await SharedPreferences.getInstance();
    await stageFullRestore(_fixture, staging);
    final raw = sqlite.sqlite3.open(p.join(staging.path, 'codecore.sqlite'));
    raw.execute('PRAGMA user_version = ${kSchemaVersion + 1}');
    raw.close();
    expect(
        await applyPendingRestore(
            dbFile: dbFile, staging: staging, prefs: prefs, coversDir: Directory(p.join(dir.path, 'covers')),
            schemaVersion: kSchemaVersion),
        isFalse);
    expect(dbFile.readAsStringSync(), 'current');
    expect(prefs.getString('theme'), isNull);
  });

  test('a manifest from a newer schema is refused', () async {
    final a = Archive()
      ..addFile(ArchiveFile.bytes(
          'manifest.json', utf8.encode(jsonEncode({'backupFormat': 1, 'schemaVersion': kSchemaVersion + 1}))));
    final zip = File(p.join(dir.path, 'newer.zip'))..writeAsBytesSync(ZipEncoder().encode(a));
    await expectLater(inspectBackup(zip, deviceId: 'x', schemaVersion: kSchemaVersion), throwsA(isA<RestoreException>()));
  });
}
