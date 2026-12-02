import 'dart:io';

import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/services/share/move_apply.dart';
import 'package:codecore/services/share/move_copy.dart';
import 'package:codecore/services/share/move_manifest.dart';
import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'move_rig.dart';

/// Pairing, confirm, manifest, copy, zip and apply between two in-memory nodes (R-369, R-370, R-377).
void main() {
  late MoveRig rig;
  late Directory neu;
  late AppDatabase live;

  setUp(() async {
    rig = await MoveRig.create();
    neu = Directory.systemTemp.createTempSync('move-new');
    live = AppDatabase(NativeDatabase.memory());
    // Playlist, favorite and plays on the old side (a = 1, b = 2, c = 3).
    await rig.db
        .into(rig.db.playlists)
        .insert(
          PlaylistsCompanion.insert(
            name: 'P',
            createdAt: 1,
            updatedAt: const Value(1),
            uuid: const Value('u1'),
          ),
        );
    for (final (i, t) in [1, 2].indexed) {
      await rig.db
          .into(rig.db.playlistTracks)
          .insert(
            PlaylistTracksCompanion.insert(
              playlistId: 1,
              trackId: t,
              position: i,
            ),
          );
    }
    await rig.db
        .into(rig.db.plays)
        .insert(PlaysCompanion.insert(trackId: 1, playedAt: 5));
    await (rig.db.update(rig.db.tracks)..where((t) => t.id.equals(1))).write(
      const TracksCompanion(isFavorite: Value(true), playCount: Value(3)),
    );
  });
  tearDown(() async {
    await live.close();
    await rig.dispose();
    neu.deleteSync(recursive: true);
  });

  Map<String, String> hashes(Directory d) => {
    for (final f in d.listSync(recursive: true).whereType<File>())
      f.path: sha256.convert(f.readAsBytesSync()).toString(),
  };

  Future<String> dump() async => [
    for (final t in await rig.db.select(rig.db.tracks).get())
      '${t.id}|${t.path}|${t.playCount}|${t.isFavorite}',
    for (final x in await rig.db.select(rig.db.plays).get()) 'play${x.trackId}',
  ].join('\n');

  Future<List<(String, String)>> rows(String sql) async {
    final db = AppDatabase(
      NativeDatabase(File(p.join(neu.path, 'restore', 'codecore.sqlite'))),
    );
    final r = [
      for (final x in await db.customSelect(sql).get())
        (x.read<String>('a'), x.read<String>('b')),
    ];
    await db.close();
    return r;
  }

  /// Everything the new device does between «Ricevi qui» and the apply, as `MoveController.startWith` does.
  Future<(MoveManifest, MoveCopyResult, MoveCopy)> run(
    MoveMode mode, {
    void Function(Directory music)? prepare,
  }) async {
    await rig.pair();
    expect(rig.trusted, contains(rig.idA.fingerprint));
    expect(await rig.client.capable(), isTrue);
    await rig.client.start(ownSchemaVersion: rig.db.schemaVersion);
    expect(rig.asked, ['New phone'], reason: 'the old device confirmed once');
    final manifest = await rig.client.manifest();
    final music = Directory(p.join(neu.path, 'Music'))..createSync();
    prepare?.call(music);
    final copy = MoveCopy(
      sha: rig.client.sha,
      openFile: rig.client.openFile,
      musicRoot: music.path,
      podcastsDir: p.join(neu.path, 'pod'),
      freeSpace: (_) async => null,
    );
    final res = await copy.run(manifest);
    final zip = File(p.join(neu.path, 'backup.zip'));
    await rig.client.downloadBackup(zip);
    final byN = {for (final f in manifest.files) f.n: f};
    final fileMap = <String, String>{
      for (final r in res.copied)
        oldPathOf(manifest.folders[byN[r.n]!.folder], byN[r.n]!.relPath):
            r.dest!,
    };
    await MoveApply(
      db: live,
      staging: Directory(p.join(neu.path, 'restore')),
      coversDir: Directory(p.join(neu.path, 'covers')),
      scanFolder: (f) async {
        // Stands in for the scanner: the copied files are found at their new paths.
        for (final e in Directory(
          f.path,
        ).listSync(recursive: true).whereType<File>()) {
          await live
              .into(live.tracks)
              .insert(
                TracksCompanion.insert(
                  path: e.path,
                  title: p.basename(e.path),
                  albumKey: 'k',
                  format: 'mp3',
                  sizeBytes: 1,
                  mtimeMs: 1,
                  addedAt: 1,
                  folderId: Value(f.id),
                ),
              );
        }
      },
    ).apply(
      backupZip: zip,
      folderMap: MoveCopy.plan(
        manifest,
        musicRoot: copy.musicRoot,
        podcastsDir: copy.podcastsDir,
      ),
      fileMap: fileMap,
      podcastsDir: copy.podcastsDir,
      mode: mode,
    );
    return (manifest, res, copy);
  }

  test('replace on an empty new library: files equal, old untouched, data resolved at the new paths', () async {
    final before = hashes(rig.dir), oldDb = await dump();
    final (m, res, _) = await run(MoveMode.replace);
    expect(hashes(rig.dir), before, reason: 'old files unchanged (R-377)');
    expect(await dump(), oldDb, reason: 'old DB unchanged (R-377)');
    expect(rig.mine, contains(rig.idA.fingerprint));
    expect(
      m.files,
      hasLength(4),
      reason: 'no ignored, missing, offline, cache, outside or stream rows',
    );
    expect(res.skipped, isEmpty);
    final byN = {for (final f in m.files) f.n: f};
    for (final r in res.copied) {
      final old = oldPathOf(m.folders[byN[r.n]!.folder], byN[r.n]!.relPath);
      expect(
        sha256.convert(File(r.dest!).readAsBytesSync()),
        sha256.convert(File(old).readAsBytesSync()),
        reason: 'R-370',
      );
    }
    final music = p.join(neu.path, 'Music');
    expect(
      await rows(
        "SELECT path AS a, title AS b FROM tracks WHERE title IN ('a.mp3','b.mp3','c.mp3') ORDER BY title",
      ),
      [
        (p.join(music, 'Musica', 'a.mp3'), 'a.mp3'),
        (p.join(music, 'Musica', 'sub', 'b.mp3'), 'b.mp3'),
        (p.join(music, 'Altra', 'c.mp3'), 'c.mp3'),
      ],
    );
    expect(await rows("SELECT name AS a, uuid AS b FROM playlists"), [
      ('P', 'u1'),
    ]);
    expect(
      await rows(
        "SELECT title AS a, CAST(play_count AS TEXT) || is_favorite AS b FROM tracks WHERE title = 'a.mp3'",
      ),
      [('a.mp3', '31')],
    );
    expect(
      await rows(
        'SELECT t.title AS a, CAST(count(*) AS TEXT) AS b FROM plays x JOIN tracks t ON t.id = x.track_id GROUP BY t.title',
      ),
      [('a.mp3', '1')],
    );
    expect(
      await rows(
        'SELECT t.title AS a, CAST(x.position AS TEXT) AS b FROM playlist_tracks x JOIN tracks t ON t.id = x.track_id ORDER BY x.position',
      ),
      [('a.mp3', '0'), ('b.mp3', '1')],
    );
  });

  test('merge on a non-empty new library: scanned copies resolve playlist and plays, nothing of the old side changes', () async {
    await live
        .into(live.tracks)
        .insert(
          TracksCompanion.insert(
            path: '/own/o.mp3',
            title: 'own',
            albumKey: 'k',
            format: 'mp3',
            sizeBytes: 1,
            mtimeMs: 1,
            addedAt: 1,
          ),
        );
    final before = hashes(rig.dir), oldDb = await dump();
    await run(MoveMode.merge);
    expect(hashes(rig.dir), before);
    expect(await dump(), oldDb);
    final ids = {
      for (final t in await live.select(live.tracks).get()) t.title: t.id,
    };
    expect(ids.keys, containsAll(['own', 'a.mp3', 'b.mp3', 'c.mp3']));
    expect(
      {for (final i in await live.select(live.playlistTracks).get()) i.trackId},
      {ids['a.mp3'], ids['b.mp3']},
    );
    expect(
      [for (final x in await live.select(live.plays).get()) x.trackId],
      [ids['a.mp3']],
    );
  });

  test('name collision on the new side: the copy is renamed and the plays stay on the moved track', () async {
    final (_, res, _) = await run(
      MoveMode.replace,
      prepare: (music) => File(p.join(music.path, 'Musica', 'a.mp3'))
        ..createSync(recursive: true)
        ..writeAsStringSync('other'),
    );
    final taken = p.join(neu.path, 'Music', 'Musica', 'a.mp3');
    expect(
      File(taken).readAsStringSync(),
      'other',
      reason: 'never overwritten',
    );
    final moved = res.copied
        .firstWhere((r) => File(r.dest!).readAsStringSync().startsWith('AAAA'))
        .dest!;
    expect(moved, isNot(taken));
    expect(
      await rows(
        "SELECT path AS a, CAST(play_count AS TEXT) AS b FROM tracks WHERE title = 'a.mp3'",
      ),
      [(moved, '3')],
    );
    expect(
      await rows(
        'SELECT t.path AS a, CAST(count(*) AS TEXT) AS b FROM plays x JOIN tracks t ON t.id = x.track_id GROUP BY t.path',
      ),
      [(moved, '1')],
    );
  });
}
