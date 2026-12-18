import 'dart:io';

import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/playlist_repository.dart';
import 'package:codecore/services/library/app_trash.dart';
import 'package:codecore/services/library/better_version.dart';
import 'package:codecore/services/online/ytdlp/youtube_service.dart';
import 'package:codecore/services/tags/tag_backups.dart';
import 'package:codecore/core/tags/tag_reader.dart';
import 'package:codecore/services/tags/tag_writer.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import '../../support/temp_dir.dart';
import 'package:path/path.dart' as p;
import 'package:codecore/data/repositories/track_write_repository.dart';

class _Reader implements TagReader {
  @override
  Future<TagInfo> read(String path, {bool withCover = true}) async =>
      const TagInfo(bitrateKbps: 256, durationMs: 201000, sampleRateHz: 44100);
}

class _LongReader implements TagReader {
  _LongReader(this.ms);
  final int ms;
  @override
  Future<TagInfo> read(String path, {bool withCover = true}) async => TagInfo(bitrateKbps: 256, durationMs: ms);
}

class _FailingReader implements TagReader {
  @override
  Future<TagInfo> read(String path, {bool withCover = true}) async => throw StateError('unreadable');
}

class _Unused implements YoutubeService {
  @override
  dynamic noSuchMethod(Invocation i) => throw UnimplementedError();
}

void main() {
  late Directory tmp;
  late AppDatabase db;
  late String support, music;
  late Track track;
  late File sentinel;
  var tagCalls = <(String, TagChanges)>[];

  setUp(() async {
    tagCalls = [];
    tmp = tempDir('bvr_');
    support = p.join(tmp.path, 'support');
    music = p.join(tmp.path, 'music');
    await Directory(music).create(recursive: true);
    await Directory(p.join(support, 'better')).create(recursive: true);
    await File(p.join(music, 'Song.mp3')).writeAsString('old-bytes');
    sentinel = File(p.join(music, 'Other.mp3'))..writeAsStringSync('other');
    db = AppDatabase(NativeDatabase.memory());
    await TrackWriteRepository(db).upsertBatch([
      TracksCompanion.insert(
        path: p.join(music, 'Song.mp3'),
        title: 'Song',
        albumKey: 'k',
        format: 'mp3',
        sizeBytes: 9,
        mtimeMs: 1,
        addedAt: 1,
        artist: const Value('Band'),
        durationMs: const Value(200000),
        bitrateKbps: const Value(96),
        isFavorite: const Value(true),
        playCount: const Value(10),
        lyricsPlain: const Value('la la'),
        year: const Value(1999),
      ),
    ]);
    track = (await db.select(db.tracks).get()).single;
    final pl = PlaylistRepository(db);
    final a = await pl.create('A'), b = await pl.create('B');
    await pl.addTracks(a, [track.id]);
    await pl.addTracks(b, [track.id]);
    for (var i = 0; i < 10; i++) {
      await db.into(db.plays).insert(PlaysCompanion.insert(trackId: track.id, playedAt: i));
    }
  });

  tearDown(() async {
    await db.close();
  });

  Future<BetterVersionCandidate> candidate({String ext = 'm4a'}) async {
    final f = File(p.join(support, 'better', 'v1.$ext'))..writeAsStringSync('new-audio-bytes');
    return BetterVersionCandidate(track: track, tempPath: f.path, truncated: false, kbps: 256, format: ext);
  }

  BetterVersionService svc({bool tags = false, Future<List<String>> Function(List<String>)? del, TagReader? reader}) =>
      BetterVersionService(
        db: db,
        youtube: _Unused(),
        reader: reader ?? _Reader(),
        trash: AppTrash(supportDir: () async => support, db: db, clock: () => DateTime(2026, 1, 1)),
        supportDir: () async => support,
        writeTagsEnabled: () => tags,
        writeTags: (path, c) async {
          tagCalls.add((path, c));
          return const FileStamp(77, 88);
        },
        deleteOld: del,
      );

  Future<Track> row() async => (await db.select(db.tracks).get()).firstWhere((t) => t.id == track.id);

  test('replace keeps id, playlists, plays, favorite, lyrics; old file in the trash', () async {
    final r = await svc().replace(await candidate());
    expect(r.ok, isTrue);
    final t = await row();
    expect(t.path, p.join(music, 'Song.m4a'));
    expect((t.format, t.bitrateKbps, t.durationMs, t.sha256), ('m4a', 256, 201000, null));
    expect((t.isFavorite, t.lyricsPlain, t.id), (true, 'la la', track.id));
    expect(await (db.select(db.playlistTracks)..where((x) => x.trackId.equals(track.id))).get(), hasLength(2));
    expect(await (db.select(db.plays)..where((x) => x.trackId.equals(track.id))).get(), hasLength(10));
    expect(File(p.join(music, 'Song.mp3')).existsSync(), isFalse);
    expect(await File(t.path).readAsString(), 'new-audio-bytes');
    final entries = await AppTrash(supportDir: () async => support, db: db).list();
    expect(entries.single.trackId, track.id);
    expect(await File(entries.single.file).readAsString(), 'old-bytes');
    expect(Directory(p.join(support, 'better')).listSync(), isEmpty);
    expect(sentinel.existsSync(), isTrue);
    expect(tagCalls, isEmpty);
  });

  test('tag writing: off -> no call, on -> one call with the track values', () async {
    await svc(tags: true).replace(await candidate());
    expect(tagCalls, hasLength(1));
    expect(tagCalls.single.$1, p.join(music, 'Song.m4a'));
    expect((tagCalls.single.$2.title, tagCalls.single.$2.artist, tagCalls.single.$2.year), ('Song', 'Band', 1999));
    final t = await row();
    expect((t.sizeBytes, t.mtimeMs), (77, 88));
  });

  test('same extension: the new file takes the old place', () async {
    final r = await svc().replace(await candidate(ext: 'mp3'));
    expect(r.ok, isTrue);
    expect(await File(p.join(music, 'Song.mp3')).readAsString(), 'new-audio-bytes');
    final e = (await AppTrash(supportDir: () async => support, db: db).list()).single;
    expect(await File(e.file).readAsString(), 'old-bytes');
  });

  test('old file cannot be deleted (system dialog refused) -> undone, row unchanged, no duplicate', () async {
    final s = BetterVersionService(
      db: db,
      youtube: _Unused(),
      reader: _Reader(),
      trash: AppTrash(supportDir: () async => support, db: db),
      supportDir: () async => support,
      writeTagsEnabled: () => true,
      writeTags: (_, _) async => throw StateError('no tags after a failed replace'),
      deleteOld: (_) async => const [],
      deleteFile: (_) async => throw const FileSystemException('refused'),
    );
    final r = await s.replace(await candidate());
    expect(r.cause, ReplaceCause.deleteRefused);
    final t = await row();
    expect((t.path, t.bitrateKbps, t.format, t.durationMs), (p.join(music, 'Song.mp3'), 96, 'mp3', 200000));
    expect(File(p.join(music, 'Song.mp3')).readAsStringSync(), 'old-bytes');
    expect(File(p.join(music, 'Song.m4a')).existsSync(), isFalse);
    expect(Directory(music).listSync().length, 2); // Song.mp3 + sentinel
    expect(await AppTrash(supportDir: () async => support, db: db).list(), isEmpty);
    expect(Directory(p.join(support, 'trash')).listSync(), isEmpty);
    expect(sentinel.existsSync(), isTrue);
  });

  test('system dialog deletes it instead -> replaced', () async {
    final s = BetterVersionService(
      db: db,
      youtube: _Unused(),
      reader: _Reader(),
      trash: AppTrash(supportDir: () async => support, db: db),
      supportDir: () async => support,
      writeTagsEnabled: () => false,
      writeTags: (_, _) async => const FileStamp(1, 1),
      deleteOld: (paths) async {
        for (final x in paths) {
          File(x).deleteSync();
        }
        return paths;
      },
      deleteFile: (_) async => throw const FileSystemException('plain delete refused'),
    );
    expect((await s.replace(await candidate())).ok, isTrue);
    expect((await row()).path, p.join(music, 'Song.m4a'));
  });

  test('a row failing in the transaction (target path owned by another row) -> undone', () async {
    await TrackWriteRepository(db).upsertBatch([
      TracksCompanion.insert(
          path: p.join(music, 'Song.m4a'), title: 'X', albumKey: 'k', format: 'm4a', sizeBytes: 1, mtimeMs: 1, addedAt: 1),
    ]);
    final r = await svc().replace(await candidate());
    expect(r.ok, isFalse);
    expect(File(p.join(music, 'Song.mp3')).readAsStringSync(), 'old-bytes');
    expect((await row()).bitrateKbps, 96);
  });

  test('a target name already taken -> nothing touched', () async {
    File(p.join(music, 'Song.m4a')).writeAsStringSync('someone else');
    final r = await svc().replace(await candidate());
    expect(r.ok, isFalse);
    expect(await File(p.join(music, 'Song.m4a')).readAsString(), 'someone else');
    expect((await row()).bitrateKbps, 96);
    expect(await AppTrash(supportDir: () async => support, db: db).list(), isEmpty);
  });

  test('same extension: a failure after the new file took the place puts the old file back', () async {
    final s = BetterVersionService(
      db: db,
      youtube: _Unused(),
      reader: _FailingReader(),
      trash: AppTrash(supportDir: () async => support, db: db),
      supportDir: () async => support,
      writeTagsEnabled: () => false,
      writeTags: (_, _) async => const FileStamp(1, 1),
    );
    final r = await s.replace(await candidate(ext: 'mp3'));
    expect(r.ok, isFalse);
    expect(File(p.join(music, 'Song.mp3')).readAsStringSync(), 'old-bytes');
    expect((await row()).bitrateKbps, 96);
    expect(Directory(p.join(support, 'trash')).listSync(), isEmpty);
  });

  test('a temp file in its own folder: the folder goes too after a replace and after a discard', () async {
    Future<BetterVersionCandidate> nested() async {
      final f = File(p.join(support, 'better', 'dl-1', 'v1.m4a'))
        ..createSync(recursive: true)
        ..writeAsStringSync('new-audio-bytes');
      return BetterVersionCandidate(track: track, tempPath: f.path, truncated: false);
    }

    await svc().discard(await nested());
    expect(Directory(p.join(support, 'better')).listSync(), isEmpty);
    expect((await svc().replace(await nested())).ok, isTrue);
    expect(Directory(p.join(support, 'better')).listSync(), isEmpty);
  });

  group('publishAs (Android MediaStore)', () {
    BetterVersionService withPub(PublishAs pub, {Future<void> Function(String)? del, Future<List<String>> Function(List<String>)? dlg}) =>
        BetterVersionService(
          db: db,
          youtube: _Unused(),
          reader: _Reader(),
          trash: AppTrash(supportDir: () async => support, db: db),
          supportDir: () async => support,
          writeTagsEnabled: () => false,
          writeTags: (_, _) async => const FileStamp(1, 1),
          deleteOld: dlg,
          deleteFile: del,
          publishAs: pub,
        );

    Future<String?> okPub(String src, String dest) async {
      File(dest).writeAsStringSync(File(src).readAsStringSync());
      return dest;
    }

    test('published at the old folder and name, then the old file is deleted', () async {
      final calls = <String>[];
      final r = await withPub((s, d) {
        calls.add(p.basename(d));
        return okPub(s, d);
      }).replace(await candidate());
      expect(r.ok, isTrue);
      expect(calls, ['Song.m4a']);
      expect((await row()).path, p.join(music, 'Song.m4a'));
      expect(File(p.join(music, 'Song.mp3')).existsSync(), isFalse);
      expect(File('$music/Song.m4a.part').existsSync(), isFalse);
    });

    test('publish refused: nothing changed, trash empty', () async {
      final r = await withPub((_, _) async => throw const FileSystemException('MediaStore refused')).replace(await candidate());
      expect(r.cause, ReplaceCause.io);
      expect(File(p.join(music, 'Song.mp3')).readAsStringSync(), 'old-bytes');
      expect((await row()).path, p.join(music, 'Song.mp3'));
      expect(await AppTrash(supportDir: () async => support, db: db).list(), isEmpty);
    });

    test('delete of the old file refused after the publish: the published file is removed, row back', () async {
      final r = await withPub(okPub,
          del: (x) async {
            if (x.endsWith('.mp3')) throw const FileSystemException('refused');
            File(x).deleteSync();
          },
          dlg: (_) async => const []).replace(await candidate());
      expect(r.cause, ReplaceCause.deleteRefused);
      expect(File(p.join(music, 'Song.m4a')).existsSync(), isFalse);
      expect(File(p.join(music, 'Song.mp3')).readAsStringSync(), 'old-bytes');
      expect((await row()).path, p.join(music, 'Song.mp3'));
      expect(await AppTrash(supportDir: () async => support, db: db).list(), isEmpty);
    });

    test('same extension: old deleted first, then published; a publish failure writes the old back', () async {
      final back = <String>[];
      var n = 0;
      final r = await withPub((s, d) async {
        if (n++ == 0) throw const FileSystemException('refused');
        back.add(File(s).readAsStringSync());
        return okPub(s, d);
      }).replace(await candidate(ext: 'mp3'));
      expect(r.cause, ReplaceCause.io);
      expect(back, ['old-bytes']);
      expect(File(p.join(music, 'Song.mp3')).readAsStringSync(), 'old-bytes');
      expect(await AppTrash(supportDir: () async => support, db: db).list(), isEmpty);
    });

    test('a renamed result («Song (1).m4a») is removed and the replace fails', () async {
      final r = await withPub((s, d) async {
        final other = p.join(p.dirname(d), 'Song (1).m4a');
        File(other).writeAsStringSync('x');
        return other;
      }).replace(await candidate());
      expect(r.ok, isFalse);
      expect(File(p.join(music, 'Song (1).m4a')).existsSync(), isFalse);
      expect((await row()).path, p.join(music, 'Song.mp3'));
    });
  });

  Future<void> setTrimOnRow() => (db.update(db.tracks)..where((t) => t.id.equals(track.id))).write(
    const TracksCompanion(trimStartMs: Value(10000), trimEndMs: Value(150000), trimUpdatedAt: Value(5)),
  );

  test('trim: a +5 s file drops the points and says so', () async {
    await setTrimOnRow();
    final r = await svc(reader: _LongReader(205000)).replace(await candidate());
    expect((r.ok, r.trimDropped), (true, true));
    final t = await row();
    expect((t.trimStartMs, t.trimEndMs, t.durationMs), (null, null, 205000));
  });

  test('trim: a +1 s file keeps the points and says nothing', () async {
    await setTrimOnRow();
    final r = await svc().replace(await candidate());
    expect((r.ok, r.trimDropped), (true, false));
    final t = await row();
    expect((t.trimStartMs, t.trimEndMs), (10000, 150000));
  });

  test('trim: an undo after a dropped trim puts the three columns back', () async {
    await setTrimOnRow();
    final s = BetterVersionService(
      db: db,
      youtube: _Unused(),
      reader: _LongReader(205000),
      trash: AppTrash(supportDir: () async => support, db: db),
      supportDir: () async => support,
      writeTagsEnabled: () => false,
      writeTags: (_, _) async => throw StateError('no tags'),
      deleteOld: (_) async => const [],
      deleteFile: (_) async => throw const FileSystemException('refused'),
    );
    final r = await s.replace(await candidate());
    expect(r.cause, ReplaceCause.deleteRefused);
    final t = await row();
    expect((t.trimStartMs, t.trimEndMs, t.trimUpdatedAt, t.durationMs), (10000, 150000, 5, 200000));
  });
}
