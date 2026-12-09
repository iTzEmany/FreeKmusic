import 'dart:io';

import 'package:codecore/core/constants.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/providers/better_version_providers.dart';
import 'package:codecore/services/library/app_trash.dart';
import 'package:codecore/services/library/better_version.dart';
import 'package:codecore/services/online/ytdlp/youtube_service.dart';
import 'package:codecore/core/online/yt_types.dart';
import 'package:codecore/services/tags/tag_backups.dart';
import 'package:codecore/core/tags/tag_reader.dart';
import 'package:dio/dio.dart' show CancelToken;
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import '../../support/fake_ytm.dart';
import 'package:codecore/data/repositories/track_write_repository.dart';

class FakeYt implements YoutubeService {
  FakeYt(this.results, {this.ext = 'm4a', this.fail = false});
  final List<YtResult> results;
  final String ext;
  final bool fail;
  final dirs = <String>[];

  @override
  Future<List<YtResult>> searchSongs(String query, {int limit = 5}) async => results;

  @override
  Stream<DownloadProgress> download(YtResult r, Directory outDir,
      {CancelToken? cancel, DownloadOptions options = const DownloadOptions()}) async* {
    dirs.add(outDir.path);
    expect(options.format, DownloadFormat.original);
    if (fail) throw const SocketException('offline');
    final f = File(p.join(outDir.path, '${r.id}.$ext'));
    await f.writeAsString('new-audio-bytes');
    yield DownloadProgress(received: 1, total: 1, path: f.path);
  }

  @override
  dynamic noSuchMethod(Invocation i) => throw UnimplementedError('${i.memberName}');
}

class FakeReader implements TagReader {
  FakeReader(this.byExt);
  final Map<String, TagInfo> byExt;
  @override
  Future<TagInfo> read(String path, {bool withCover = true}) async =>
      byExt[p.extension(path).substring(1)] ?? const TagInfo();
}

void main() {
  late Directory tmp;
  late AppDatabase db;
  late String support, music;
  late Track track;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('bv');
    support = p.join(tmp.path, 'support');
    music = p.join(tmp.path, 'music');
    await Directory(music).create(recursive: true);
    await File(p.join(music, 'Song.mp3')).writeAsString('old-bytes');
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
      ),
    ]);
    track = (await db.select(db.tracks).get()).single;
  });

  tearDown(() async {
    await db.close();
    await tmp.delete(recursive: true);
  });

  BetterVersionService service(FakeYt yt, FakeReader r) => BetterVersionService(
    db: db,
    youtube: yt,
    reader: r,
    trash: AppTrash(supportDir: () async => support, db: db),
    supportDir: () async => support,
    writeTagsEnabled: () => false,
    writeTags: (_, _) async => const FileStamp(1, 1),
  );

  YtResult hit(int seconds) => ytmSong('v1', 'Song', artist: 'Band', seconds: seconds);

  test('downloads into better/, library untouched', () async {
    final yt = FakeYt([hit(200)]);
    final c = await service(yt, FakeReader({'m4a': const TagInfo(bitrateKbps: 256, durationMs: 200000)}))
        .search(track);
    expect(c, isNotNull);
    expect(p.dirname(p.dirname(c!.tempPath)), p.join(support, 'better')); // its own folder in better/
    expect(p.dirname(yt.dirs.single), p.join(support, 'better'));
    expect((c.kbps, c.format, c.truncated, c.oldKbps), (256, 'm4a', false, 96));
    expect(await File(track.path).readAsString(), 'old-bytes');
    expect(await Directory(music).list().length, 1);
    expect((await db.select(db.tracks).get()).single.bitrateKbps, 96);
  });

  test('online version 15 s longer is truncated; 5 s is not', () async {
    final r = FakeReader({'m4a': const TagInfo(bitrateKbps: 256, durationMs: 215000)});
    expect((await service(FakeYt([hit(215)]), r).search(track))!.truncated, isTrue);
    expect((await service(FakeYt([hit(205)]), r).search(track))!.truncated, isFalse);
  });

  test('truncated exactly at the 10 s gap: 10 s is not, 10.001 s is', () async {
    final r = FakeReader({'m4a': const TagInfo(bitrateKbps: 256)});
    final at10 = ytmSong('v1', 'Song', artist: 'Band', seconds: 210);
    expect((await service(FakeYt([at10]), r).search(track))!.truncated, isFalse);
    final over = track.copyWith(durationMs: 199999);
    expect((await service(FakeYt([at10]), r).search(over))!.truncated, isTrue);
  });

  test('a failed download leaves nothing in better/', () async {
    await expectLater(
      service(FakeYt([hit(200)], fail: true), FakeReader({})).search(track),
      throwsA(isA<BetterVersionException>()),
    );
    expect(Directory(p.join(support, 'better')).listSync(), isEmpty);
  });

  test('better/ that cannot be created is an io error, not a crash', () async {
    File(support).createSync(recursive: true); // "support" is a file: no folder can go under it
    await expectLater(
      service(FakeYt([hit(200)]), FakeReader({})).search(track),
      throwsA(isA<BetterVersionException>().having((e) => e.cause, 'cause', ReplaceCause.io)),
    );
  });

  test('no match, and a network failure', () async {
    final s = service(FakeYt([ytmSong('x', 'Other thing', artist: 'Nobody', seconds: 90)]), FakeReader({}));
    expect(await s.search(track), isNull);
    expect(
      () => service(FakeYt([hit(200)], fail: true), FakeReader({})).search(track),
      throwsA(isA<BetterVersionException>().having((e) => e.cause, 'cause', ReplaceCause.network)),
    );
  });

  test('discard deletes only the temp file; a sentinel outside better/ is never touched', () async {
    final s = service(FakeYt([hit(200)]), FakeReader({'m4a': const TagInfo(bitrateKbps: 256)}));
    final c = (await s.search(track))!;
    await s.discard(c);
    expect(File(c.tempPath).existsSync(), isFalse);
    expect(File(track.path).existsSync(), isTrue);
    // a candidate pointing at the library file is refused by the guard
    await s.discard(BetterVersionCandidate(track: track, tempPath: track.path, truncated: false));
    expect(File(track.path).existsSync(), isTrue);
    final sentinel = File(p.join(support, 'sentinel.txt'))..createSync(recursive: true);
    await s.discard(BetterVersionCandidate(track: track, tempPath: sentinel.path, truncated: false));
    expect(sentinel.existsSync(), isTrue);
  });

  test('available only in the full flavor', () {
    final c = ProviderContainer();
    addTearDown(c.dispose);
    expect(c.read(betterVersionAvailableProvider), kEnableYoutube);
  });
}
