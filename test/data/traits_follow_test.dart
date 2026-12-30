// R-439: a hand correction follows the song (merge, download of a stream, better version, trash).
// Rows are written and read with raw SQL: what is checked is what stays in `track_traits`.
import 'dart:io';

import 'package:codecore/core/tags/tag_reader.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/duplicate_repository.dart';
import 'package:codecore/data/repositories/stream_key.dart';
import 'package:codecore/data/repositories/stream_row_repository.dart';
import 'package:codecore/data/repositories/track_traits_repository.dart';
import 'package:codecore/data/repositories/track_write_repository.dart';
import 'package:codecore/services/library/app_trash.dart';
import 'package:codecore/services/library/better_version.dart';
import 'package:codecore/services/online/ytdlp/youtube_service.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import '../support/temp_dir.dart';

class _Reader implements TagReader {
  @override
  Future<TagInfo> read(String path, {bool withCover = true}) async =>
      const TagInfo(bitrateKbps: 256, durationMs: 201000);
}

class _Unused implements YoutubeService {
  @override
  dynamic noSuchMethod(Invocation i) => throw UnimplementedError();
}

const _key = 'youtube:abcdefghijk';

void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  Future<int> song(String path, {int kind = 0, int sizeBytes = 9}) => db.into(db.tracks).insert(
    TracksCompanion.insert(
      path: path,
      title: 'Song',
      albumKey: 'k',
      format: 'mp3',
      sizeBytes: sizeBytes,
      mtimeMs: 1,
      addedAt: 1,
      durationMs: const Value(200000),
      kind: Value(kind),
      saved: Value(kind == 2),
    ),
  );

  Future<void> correct(int id, {required int at, double? bpm, String? lang}) => db.customStatement(
    'INSERT INTO track_traits (track_id, my_bpm, my_lang, my_updated_at) VALUES (?1, ?2, ?3, ?4) '
    'ON CONFLICT(track_id) DO UPDATE SET my_bpm = ?2, my_lang = ?3, my_updated_at = ?4',
    [id, bpm, lang, at],
  );

  Future<void> measured(int id, double bpm, {int size = 9}) => db.customStatement(
    'INSERT INTO track_traits (track_id, bpm, intensity, measured_size, measured_mtime, measure_version) '
    'VALUES (?1, ?2, 1, ?3, 1, $kMeasureVersion) ON CONFLICT(track_id) DO UPDATE SET bpm = ?2, intensity = 1, '
    'measured_size = ?3, measured_mtime = 1, measure_version = $kMeasureVersion',
    [id, bpm, size],
  );

  /// (my_bpm, my_lang, my_updated_at, bpm) of the row, null when there is no row.
  Future<(double?, String?, int?, double?)?> row(int id) async {
    final r = await db
        .customSelect('SELECT my_bpm, my_lang, my_updated_at, bpm FROM track_traits WHERE track_id = $id')
        .getSingleOrNull();
    if (r == null) return null;
    return (
      r.readNullable<double>('my_bpm'),
      r.readNullable<String>('my_lang'),
      r.readNullable<int>('my_updated_at'),
      r.readNullable<double>('bpm'),
    );
  }

  test('merge of three copies: the newest correction wins, on the third too', () async {
    final keep = await song('/keep.flac'), second = await song('/second.mp3'), third = await song('/third.mp3');
    await correct(second, at: 10, bpm: 90);
    await correct(third, at: 20, bpm: 100);
    await DuplicateRepository(db).merge(keep, [second, third]);
    expect((await row(keep))!.$1, 100);
  });

  group('merge of duplicates', () {
    late int keep, drop;
    setUp(() async {
      keep = await song('/keep.flac');
      drop = await song('/drop.mp3');
    });
    Future<void> merge() => DuplicateRepository(db).merge(keep, [drop]);

    test('no corrections: none appear, the measure of the kept file stays', () async {
      await measured(keep, 80);
      await measured(drop, 160);
      await merge();
      expect(await row(keep), (null, null, null, 80.0));
      expect(await row(drop), (null, null, null, 160.0));
    });

    test('only the hidden copy corrected: the kept one takes it, the copy keeps its own', () async {
      await measured(keep, 80);
      await correct(drop, at: 10, bpm: 140, lang: 'it');
      await merge();
      expect(await row(keep), (140.0, 'it', 10, 80.0));
      expect(await row(drop), (140.0, 'it', 10, null));
    });

    test('both corrected: the newest wins', () async {
      await correct(keep, at: 20, bpm: 100);
      await correct(drop, at: 10, bpm: 140);
      await merge();
      expect(await row(keep), (100.0, null, 20, null));
      await correct(drop, at: 30, bpm: 150);
      await merge();
      expect(await row(keep), (150.0, null, 30, null));
    });

    test('newest is «back to automatic»: it wins', () async {
      await measured(keep, 80);
      await correct(keep, at: 10, bpm: 100);
      await correct(drop, at: 20);
      await merge();
      expect(await row(keep), (null, null, 20, 80.0));
    });

    test('several copies: the newest of all', () async {
      final third = await song('/third.mp3');
      await correct(drop, at: 30, bpm: 130);
      await correct(third, at: 20, bpm: 120);
      await DuplicateRepository(db).merge(keep, [drop, third]);
      expect((await row(keep))!.$1, 130);
    });
  });

  group('streaming song downloaded', () {
    late StreamRowRepository streams;
    setUp(() => streams = StreamRowRepository(db));

    test('the file was already there: the correction made while streaming moves to it', () async {
      final shadow = await song(streamPathOf(_key), kind: 2);
      final file = await song('/dl.m4a');
      await correct(shadow, at: 10, bpm: 140, lang: 'it');
      expect(await streams.mergeStreamRow(_key, file), shadow);
      expect(await row(file), (140.0, 'it', 10, null));
    });

    test('promoted: same row, same correction', () async {
      final tmp = tempDir('follow_');
      final f = File(p.join(tmp.path, 'dl.m4a'))..writeAsStringSync('bytes');
      final shadow = await song(streamPathOf(_key), kind: 2);
      final folder = await db.into(db.folders).insert(FoldersCompanion.insert(path: tmp.path, addedAt: 1));
      await correct(shadow, at: 10, bpm: 140);
      expect((await streams.promoteStreamRow(_key, f.path, folder, f))!.id, shadow);
      expect(await row(shadow), (140.0, null, 10, null));
    });

    test('«Libera spazio» back to streaming: the newest of file and old stream row stays, also after restore', () async {
      final shadow = await song(streamPathOf(_key), kind: 2);
      final file = await song('/dl.m4a');
      await correct(file, at: 10, bpm: 100);
      await correct(shadow, at: 20, bpm: 140);
      final before = await streams.demoteToStream(file, _key);
      expect(await row(file), (140.0, null, 20, null));
      await streams.restoreRow(before!);
      expect(await row(file), (140.0, null, 20, null));
    });

    test('vanished video replaced by one already there: the newest correction follows the row', () async {
      final old = await song(streamPathOf(_key), kind: 2);
      final other = await song(streamPathOf('youtube:lmnopqrstuv'), kind: 2);
      await correct(other, at: 10, bpm: 140);
      expect(await streams.rekeyStream(old, 'youtube:lmnopqrstuv'), isTrue);
      expect(await row(old), (140.0, null, 10, null));
    });
  });

  group('better version and trash', () {
    late Directory tmp;
    late String support, music;
    late int id;

    setUp(() async {
      tmp = tempDir('follow_bv_');
      support = p.join(tmp.path, 'support');
      music = p.join(tmp.path, 'music');
      await Directory(music).create(recursive: true);
      await Directory(p.join(support, 'better')).create(recursive: true);
      await File(p.join(music, 'Song.mp3')).writeAsString('old-bytes');
      id = await song(p.join(music, 'Song.mp3'));
    });

    AppTrash trash() => AppTrash(supportDir: () async => support, db: db);

    Future<AppTrashEntry> replace() async {
      final temp = File(p.join(support, 'better', 'x.m4a'))..writeAsStringSync('the much better new bytes');
      final service = BetterVersionService(
        db: db,
        youtube: _Unused(),
        reader: _Reader(),
        trash: trash(),
        supportDir: () async => support,
        writeTagsEnabled: () => false,
        writeTags: (_, _) => throw UnimplementedError(),
      );
      final track = (await db.select(db.tracks).get()).single;
      final r = await service.replace(BetterVersionCandidate(track: track, tempPath: temp.path, truncated: false));
      expect(r.ok, isTrue, reason: '$r');
      return (await trash().list()).single;
    }

    test('replaced: the correction stays, the measure is pending', () async {
      await measured(id, 80);
      await correct(id, at: 10, bpm: 140);
      final traits = TrackTraitsRepository(db);
      expect(await traits.pendingCount(), 0);
      await replace();
      expect(await row(id), (140.0, null, 10, 80.0));
      expect(await traits.pendingCount(), 1);
    });

    test('undone: the correction is there, as changed in between', () async {
      await measured(id, 80);
      await correct(id, at: 10, bpm: 140);
      final e = await replace();
      await correct(id, at: 20, bpm: 150);
      expect((await trash().restore(e)).ok, isTrue);
      expect(await row(id), (150.0, null, 20, 80.0));
    });

    test('row purged meanwhile: restore brings back neither row nor correction', () async {
      await correct(id, at: 10, bpm: 140);
      final e = await replace();
      await TrackWriteRepository(db).deleteTracks([id]);
      expect((await trash().restore(e)).ok, isFalse);
      expect(await db.select(db.tracks).get(), isEmpty);
      expect(await row(id), isNull);
    });
  });
}
