import 'dart:io';

import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/providers/continue_providers.dart';
import 'package:codecore/providers/database_providers.dart';
import 'package:codecore/providers/player_providers.dart' show onlineEntriesProvider;
import 'package:codecore/providers/youtube_providers.dart' show downloadIndexProvider;
import 'package:codecore/services/online/ytdlp/download_index.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory tmp;
  late AppDatabase db;

  setUp(() {
    tmp = Directory.systemTemp.createTempSync('cont_paths');
    db = AppDatabase(NativeDatabase.memory());
  });
  tearDown(() async {
    await db.close();
    tmp.deleteSync(recursive: true);
  });

  Future<int> row(String path, int kind) async {
    await db.into(db.tracks).insert(TracksCompanion.insert(
        path: path, title: 't', albumKey: 'k', format: 'mp3', sizeBytes: 1, mtimeMs: 1, addedAt: 1, kind: Value(kind)));
    return (await (db.select(db.tracks)..where((t) => t.path.equals(path))).getSingle()).id;
  }

  ProviderContainer make(Future<DownloadIndex> Function() index) {
    final c = ProviderContainer(overrides: [
      databaseProvider.overrideWithValue(db),
      onlineEntriesProvider.overrideWithValue(null),
      downloadIndexProvider.overrideWith((ref) => index()),
    ]);
    addTearDown(c.dispose);
    return c;
  }

  test('pathsOf serves music files and downloaded stream rows, not undownloaded ones', () async {
    final music = File(p.join(tmp.path, 'a.mp3'))..writeAsStringSync('x');
    final dl = File(p.join(tmp.path, 'dl.mp3'))..writeAsStringSync('x');
    final idx = DownloadIndex(File(p.join(tmp.path, 'downloads.json')));
    await idx.add('abcdefghijk', dl.path);
    final m = await row(music.path, 0);
    final gone = await row(p.join(tmp.path, 'missing.mp3'), 0);
    final s1 = await row('stream:youtube:abcdefghijk', 2);
    final s2 = await row('stream:youtube:zzzzzzzzzzz', 2);
    final ep = await row('${music.path}.ep', 1);
    final c = make(() async => idx);
    final paths = await c.read(continuePlayerProvider).pathsOf([m, gone, s1, s2, ep]);
    expect(paths, {m: music.path, s1: dl.path});
  });

  test('an index that fails to load does not break the library files', () async {
    final music = File(p.join(tmp.path, 'a.mp3'))..writeAsStringSync('x');
    final m = await row(music.path, 0);
    final s1 = await row('stream:youtube:abcdefghijk', 2);
    final c = make(() async => throw StateError('index'));
    expect(await c.read(continuePlayerProvider).pathsOf([m, s1]), {m: music.path});
  });
}
