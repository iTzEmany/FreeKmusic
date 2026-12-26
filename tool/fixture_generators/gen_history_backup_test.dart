// Generator (fase 259): a backup with 50,000 listens over 3 years, for the «Cronologia» scenario of
// scripts/perf_device.py. Its 2,000 tracks are the first 2,000 files of scripts/perf_library.py as that script pushes
// them to the .perf app, so «Sostituisci» there finds them on disk. Same seed, same data. Not committed: build/perf/.
// Run: flutter test tool/fixture_generators/gen_history_backup_test.dart   (GEN_OUT=<dir> to write elsewhere)
import 'dart:io';
import 'dart:math';

import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/services/backup/backup_service.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

const _music = '/storage/emulated/0/Android/data/com.freekmusic.player.perf/files/Music';
// The same lists and title rule as scripts/perf_library.py.
const _words = ['notte', 'estate', 'mare', 'strada', 'luce', 'vento', 'città', 'cuore', //
  'fuoco', 'treno', 'sogno', 'pioggia', 'stelle', 'tempo', 'casa', 'amore'];
const _suffixes = ['', '', '', ' (Remastered 2011)', ' - Live', ' (feat. Ospite Speciale)', ''];

String _title(int i) {
  final words = [for (var k = 0; k < 1 + i % 5; k++) _words[(i * 7 + k * 3) % _words.length]].join(' ');
  return '${words[0].toUpperCase()}${words.substring(1)} $i${_suffixes[i % _suffixes.length]}';
}

void main() {
  test('gen', () async {
    final out = Directory(Platform.environment['GEN_OUT'] ?? 'build/perf')..createSync(recursive: true);
    final work = Directory.systemTemp.createTempSync('gen_history_');
    final db = AppDatabase(NativeDatabase.memory());
    final rnd = Random(259);
    final end = DateTime.utc(2026, 12, 1).millisecondsSinceEpoch;
    const span = 3 * 365 * Duration.millisecondsPerDay;
    final at = [for (var i = 0; i < 50000; i++) (end - 1000 * rnd.nextInt(span ~/ 1000), 1 + rnd.nextInt(2000))]
      ..sort((a, b) => a.$1.compareTo(b.$1));
    final count = <int, int>{}, last = <int, int>{};
    for (final (t, id) in at) {
      count[id] = (count[id] ?? 0) + 1;
      last[id] = t;
    }
    final folder = await db.into(db.folders).insert(FoldersCompanion.insert(path: _music, addedAt: end - span));
    await db.batch((b) {
      b.insertAll(db.tracks, [
        for (var i = 0; i < 2000; i++)
          () {
            final a = i ~/ 10;
            final artist = 'Artista ${'${a ~/ 2}'.padLeft(3, '0')}';
            final album = 'Album ${'$a'.padLeft(3, '0')} ${_words[a % _words.length]}';
            final title = _title(i);
            return TracksCompanion.insert(
              id: Value(i + 1),
              path: '$_music/$artist/$album/${'${i % 10 + 1}'.padLeft(2, '0')} - $title.mp3',
              title: title,
              artist: Value(artist),
              album: Value(album),
              albumKey: '${artist.toLowerCase()}|${album.toLowerCase()}',
              format: 'mp3',
              durationMs: const Value(30000),
              sizeBytes: 1,
              mtimeMs: 1,
              addedAt: end - span + i,
              folderId: Value(folder),
              playCount: Value(count[i + 1] ?? 0),
              lastPlayedAt: Value(last[i + 1]),
            );
          }(),
      ]);
      b.insertAll(db.plays, [
        for (final (t, id) in at) PlaysCompanion.insert(trackId: id, playedAt: t, msPlayed: const Value(30000)),
      ]);
    });
    SharedPreferences.setMockInitialValues({'storageMode': 'device', 'onboardingFinished': true});
    final zip = p.join(out.path, 'history_backup.zip');
    await BackupService(
      db: db,
      prefs: await SharedPreferences.getInstance(),
      coversDir: Directory(p.join(work.path, 'covers'))..createSync(),
      downloadsFile: File(p.join(work.path, 'none.json')),
      deviceId: 'dev-perf-source',
      platform: 'android',
      now: () => DateTime.utc(2026, 12, 1),
    ).createBackup(zip);
    expect((await db.customSelect('SELECT COUNT(*) AS n FROM plays').getSingle()).read<int>('n'), 50000);
    await db.close();
    work.deleteSync(recursive: true);
    printOnFailure(zip);
  }, timeout: const Timeout(Duration(minutes: 5)));
}
