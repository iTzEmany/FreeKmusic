import 'dart:io';

import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/library/duplicate_finder.dart';
import 'package:codecore/providers/database_provider.dart';
import 'package:codecore/providers/duplicate_providers.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import '../support/temp_dir.dart';

/// «Elimina anche i file» reads the library again: a copy restored from «Brani nascosti» (or a kept copy
/// that is gone) after the merge must never lose a file.
void main() {
  late Directory dir;
  late AppDatabase db;
  late ProviderContainer c;
  late Map<String, int> ids;

  setUp(() async {
    dir = tempDir('del_merged_');
    db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    ids = {};
    for (final n in ['a', 'b', 'c']) {
      final f = File(p.join(dir.path, '$n.mp3'))..writeAsBytesSync([1, 2, 3, 4]);
      ids[n] = await db.into(db.tracks).insert(TracksCompanion.insert(
          path: f.path, title: 'Song', albumKey: 'k', format: 'mp3', sizeBytes: 4, mtimeMs: 1, addedAt: 1));
    }
    c = ProviderContainer(overrides: [databaseProvider.overrideWithValue(db)]);
    addTearDown(c.dispose);
  });

  File file(String n) => File(p.join(dir.path, '$n.mp3'));
  DuplicateSearchNotifier notifier() => c.read(duplicateSearchProvider.notifier);

  Future<void> merge(String keep, List<String> others) async {
    final entries = await c.read(duplicateRepositoryProvider).entries();
    final group = DuplicateGroup([
      for (final e in entries)
        if (e.id == ids[keep] || others.any((n) => ids[n] == e.id)) e,
    ], exact: true);
    await notifier().merge(group, ids[keep]!);
  }

  Future<void> set(String n, TracksCompanion v) =>
      (db.update(db.tracks)..where((t) => t.id.equals(ids[n]!))).write(v);
  Future<void> restore(String n) => set(n, const TracksCompanion(ignored: Value(false)));
  Future<List<int>> rows() async => [for (final t in await db.select(db.tracks).get()) t.id];

  test('a restored copy keeps its file and its row, and is not counted', () async {
    await merge('a', ['b', 'c']);
    await restore('b');
    expect([for (final e in await notifier().deletableFiles()) e.id], [ids['c']]);
    final r = await notifier().deleteMergedFiles();
    expect(file('b').existsSync(), isTrue);
    expect(file('a').existsSync(), isTrue);
    expect(file('c').existsSync(), isFalse);
    expect(r.deleted.map((e) => e.id), [ids['c']]);
    expect(r.kept.map((e) => e.id), [ids['b']]);
    expect(r.freedBytes, 4);
    expect(await rows(), [ids['a'], ids['b']]);
  });

  test('merged again the other way round: the copy now kept is never deleted', () async {
    await merge('a', ['b']);
    await restore('b');
    await merge('b', ['a']);
    await notifier().deleteMergedFiles();
    expect(file('b').existsSync(), isTrue);
    expect(file('a').existsSync(), isFalse);
  });

  for (final (name, change) in <(String, TracksCompanion)>[
    ('hidden', const TracksCompanion(ignored: Value(true))),
    ('missing', const TracksCompanion(missing: Value(true))),
  ]) {
    test('the kept copy is now $name: the other one stays', () async {
      await merge('a', ['b']);
      await set('a', change);
      await notifier().deleteMergedFiles();
      expect(file('b').existsSync(), isTrue);
    });
  }

  test('the file of the kept copy is gone: the other one stays', () async {
    await merge('a', ['b']);
    file('a').deleteSync();
    final r = await notifier().deleteMergedFiles();
    expect(file('b').existsSync(), isTrue);
    expect(r.deleted, isEmpty);
  });

  test('the row moved to another path since the merge: nothing is deleted', () async {
    await merge('a', ['b']);
    await set('b', TracksCompanion(path: Value(p.join(dir.path, 'elsewhere.mp3'))));
    await notifier().deleteMergedFiles();
    expect(file('b').existsSync(), isTrue);
  });

  test('a restored link to a dropped file keeps the file', () async {
    await merge('a', ['b', 'c']);
    file('c').deleteSync();
    Link(file('c').path).createSync(file('b').path);
    await restore('c');
    await notifier().deleteMergedFiles();
    expect(file('b').existsSync(), isTrue);
  }, skip: Platform.isWindows ? 'links need privileges' : false);

  test('a copy restored while another file is being deleted is not deleted', () async {
    await merge('a', ['b', 'c']);
    await notifier().deleteMergedFiles(
      deleter: (path) async {
        await restore('c');
        await File(path).delete();
      },
    );
    expect(file('b').existsSync(), isFalse);
    expect(file('c').existsSync(), isTrue);
  });
}
