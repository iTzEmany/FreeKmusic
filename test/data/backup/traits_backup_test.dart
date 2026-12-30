import 'dart:convert';
import 'dart:io';

import 'package:codecore/core/clock.dart';
import 'package:codecore/data/backup/user_data.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/backup_merge.dart';
import 'package:codecore/data/repositories/backup_queries.dart';
import 'package:codecore/data/repositories/playlist_sync_repository.dart';
import 'package:codecore/data/repositories/track_kinds.dart' show kStreamKind;
import 'package:codecore/data/repositories/track_traits_repository.dart';
import 'package:codecore/services/backup/restore_service.dart';
import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import '../../support/temp_dir.dart';

// R-437: measures and corrections through the backup.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  Future<AppDatabase> library() async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final folder = await db.into(db.folders).insert(FoldersCompanion.insert(path: '/music', addedAt: 1));
    for (final n in ['a', 'b', 'c']) {
      await db.into(db.tracks).insert(TracksCompanion.insert(
          path: '/music/$n.mp3', title: n, albumKey: 'k', format: 'mp3', sizeBytes: 10, mtimeMs: 20, addedAt: 1,
          artist: const Value('Art'), durationMs: const Value(60000), folderId: Value(folder)));
    }
    return db;
  }

  Future<Map<String, Map<String, Object?>>> rows(AppDatabase db) async => {
    for (final r in await db
        .customSelect('SELECT t.title, r.bpm, r.intensity, r.measured_size, r.measured_mtime, r.measure_version, '
            'r.measure_error, r.my_bpm, r.my_level, r.my_voice, r.my_lang, r.my_lang2, r.my_updated_at '
            'FROM track_traits r JOIN tracks t ON t.id = r.track_id')
        .get())
      r.read<String>('title'): {...r.data}..remove('title'),
  };

  Future<int> id(AppDatabase db, String t) async =>
      (await (db.select(db.tracks)..where((r) => r.title.equals(t))).getSingle()).id;

  /// «a» measured and corrected, «b» only unreadable, «c» only back to automatic.
  Future<AppDatabase> source() async {
    final db = await library();
    final traits = TrackTraitsRepository(db);
    await traits.saveMeasure((id: await id(db, 'a'), path: '', sizeBytes: 10, mtimeMs: 20), bpm: 101.5, intensity: 40);
    await traits.editManual([await id(db, 'a')], (bpm: (140,), level: (2,), sung: (false,), langs: ('it', 'en')), now: 500);
    await traits.saveMeasureError((id: await id(db, 'b'), path: '', sizeBytes: 10, mtimeMs: 20), 'bad file');
    await traits.editManual([await id(db, 'c')], (bpm: (null,), level: null, sung: null, langs: null), now: 700);
    return db;
  }

  Future<UserData> backup(AppDatabase db) async =>
      UserData.fromJson(jsonDecode(jsonEncode((await collectUserData(db)).toJson())) as Map<String, dynamic>);

  Future<MergeReport> merge(AppDatabase db, UserData d) async =>
      mergeUserData(db, d, await PlaylistSyncRepository(db).resolver());

  test('round trip: measures and corrections come back equal', () async {
    final from = await source(), to = await library();
    final data = await backup(from);
    expect(data.tracks.map((t) => t.ref.title), unorderedEquals(['a', 'b', 'c']));
    await merge(to, data);
    expect(await rows(to), await rows(from));
  });

  test('another file: the measure is not taken, the correction is', () async {
    final to = await library();
    await to.update(to.tracks).write(const TracksCompanion(mtimeMs: Value(99)));
    await merge(to, await backup(await source()));
    final r = await rows(to);
    expect(r.keys, unorderedEquals(['a', 'c']), reason: '«b» had only a measure');
    expect((r['a']!['bpm'], r['a']!['measured_size'], r['a']!['my_bpm']), (null, null, 140.0));
  });

  test('an older correction does not overwrite a newer one, a valid measure here stays', () async {
    final to = await library(), traits = TrackTraitsRepository(to);
    await traits.editManual([await id(to, 'a')], (bpm: (90,), level: null, sung: null, langs: null), now: 900);
    await traits.saveMeasure((id: await id(to, 'a'), path: '', sizeBytes: 10, mtimeMs: 20), bpm: 77, intensity: 1);
    await merge(to, await backup(await source()));
    final a = (await rows(to))['a']!;
    expect((a['my_bpm'], a['my_level'], a['my_updated_at'], a['bpm']), (90.0, null, 900, 77.0));
  });

  test('a measure alone for a song not here is not reported as missing; a correction is', () async {
    final to = await library();
    await (to.delete(to.tracks)..where((t) => t.title.isIn(['b', 'c']))).go();
    final report = await merge(to, await backup(await source()));
    expect(report.notFound.map((m) => m.title), ['c']);
  });

  test('absurd groups are dropped, the entry and the others are kept', () async {
    final to = await library();
    Map<String, Object?> entry(String n, Map<String, Object?> extra) =>
        {'ref': TrackRef(title: n, relPath: '$n.mp3', artist: 'Art', durationMs: 60000).toJson(), ...extra};
    final data = UserData.fromJson(jsonDecode(jsonEncode({
      'format': 1,
      'tracks': [
        entry('a', {'favorite': true, 'manual': {'bpm': 5000, 'updatedAt': 5}, 'measure': 'junk'}),
        entry('b', {'measure': {'size': 10, 'mtime': 20, 'version': 1, 'intensity': 500}, 'manual': {'level': 1, 'updatedAt': 5}}),
        entry('c', {'manual': {'level': 1, 'updatedAt': -5}}),
      ],
    })) as Map<String, dynamic>);
    await merge(to, data);
    expect((await rows(to)).keys, ['b']);
    expect((await rows(to))['b']!['my_level'], 1);
  });

  test('a date ahead of this clock: the values fill a song without a correction and never cover one', () async {
    final to = await library();
    Map<String, Object?> entry(String n, Object? at) => {
      'ref': TrackRef(title: n, relPath: '$n.mp3', artist: 'Art', durationMs: 60000).toJson(),
      'manual': {'bpm': 120, 'updatedAt': at},
    };
    final before = nowMs();
    final data = UserData.fromJson(jsonDecode(jsonEncode({
      'format': 1,
      'tracks': [entry('a', before + const Duration(days: 30).inMilliseconds), entry('b', 0), entry('c', 'soon')],
    })) as Map<String, dynamic>);
    await merge(to, data);
    final r = await rows(to);
    expect(r.keys, ['a']);
    expect(r['a']!['my_bpm'], 120.0);
    final id = (await to.select(to.tracks).get()).firstWhere((t) => t.title == 'a').id;
    await TrackTraitsRepository(to).editManual([id], (bpm: (90,), level: null, sung: null, langs: null), now: before);
    await merge(to, data);
    expect((await rows(to))['a']!['my_bpm'], 90.0, reason: 'the same backup again keeps the later edit');
  });

  test('a hostile measure group is refused whole', () {
    const ok = {'size': 10, 'mtime': 20, 'version': 1, 'intensity': 4};
    expect(TrackMeasureData.tryParse(ok), isNotNull);
    expect(TrackMeasureData.tryParse({...ok, 'intensity': null}), isNull, reason: 'neither intensity nor error');
    expect(TrackMeasureData.tryParse({...ok, 'bpm': 29}), isNull);
    expect(TrackMeasureData.tryParse({...ok, 'bpm': 301}), isNull);
  });

  test('a measure is taken only by a library song with the same date and the current version', () async {
    final to = await library();
    await to.into(to.tracks).insert(TracksCompanion.insert(
        path: 'stream:youtube:aaaaaaaaaaa', title: 's', albumKey: 'k', format: '', sizeBytes: 10, mtimeMs: 20,
        addedAt: 1, kind: const Value(kStreamKind), saved: const Value(true)));
    const stream = TrackRef(title: 's', streamKey: 'youtube:aaaaaaaaaaa');
    TrackRef song(String n) => TrackRef(title: n, relPath: '$n.mp3', artist: 'Art', durationMs: 60000);
    TrackMeasureData measure({int mtime = 20, int version = kMeasureVersion}) =>
        TrackMeasureData(intensity: 4, size: 10, mtime: mtime, version: version);
    await merge(to, UserData(createdAt: 1, tracks: [
      TrackUserData(ref: stream, saved: true, measure: measure()),
      TrackUserData(ref: song('a'), measure: measure(mtime: 21)),
      TrackUserData(ref: song('b'), measure: measure(version: kMeasureVersion - 1)),
      TrackUserData(ref: song('c'), measure: measure(version: kMeasureVersion + 1)),
    ]));
    expect(await rows(to), isEmpty);
  });

  test('a missing song with a correction and a measure is reported', () async {
    final to = await library();
    await (to.delete(to.tracks)..where((t) => t.title.equals('a'))).go();
    final report = await merge(to, await backup(await source()));
    expect(report.notFound.map((m) => m.title), ['a']);
  });

  test('a backup of an app without the fields merges with no errors and writes no traits', () async {
    final to = await library();
    await mergeBackup(File('test/fixtures/backup/v31_labels_backup.zip'), to, tempDir('traits_'));
    expect(await rows(to), isEmpty);
  });
}
