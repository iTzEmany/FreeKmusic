// Flipped by F-1534 and F-1535 (fase 246)
import 'dart:convert';
import 'dart:io';

import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/playlist_sync_repository.dart';
import 'package:codecore/data/sync/tables_sync.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, Object?> _ref() => {
  'folder': '/test/music', 'relPath': 'Artist/Album/01 One.mp3', 'title': 'One',
  'artist': 'Test Artist', 'durationMs': 201000,
  'sha256': 'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855',
};

void main() {
  test('1.9.0 texts fixture: only plain, synced and curiosities are read and written back', () {
    final fixture = jsonDecode(File('test/fixtures/wire/1.9.0/sync/texts.json').readAsStringSync()) as Map<String, Object?>;
    final entry = TextEntry.tryParse((fixture['texts']! as List).single)!;
    expect((entry.plain, entry.synced, entry.curiosities), ('la la', '[00:01.00]la la', 'Test curiosity'));
    expect(entry.toJson().keys.toSet(), {'ref', 'plain', 'synced', 'curiosities'});
  });

  test('credits and details keys are ignored today (F-1534 reads them)', () {
    final e = TextEntry.tryParse({'ref': _ref(), 'plain': 'x', 'credits': 'c', 'details': 'd', 'lyricsLines': 'k'})!;
    expect(e.toJson().keys.toSet(), {'ref', 'plain'});
  });

  test('an entry with three empty texts is dropped (tables_sync.dart:85)', () {
    expect(TextEntry.tryParse({'ref': _ref()}), isNull);
    expect(TextEntry.tryParse({'ref': _ref(), 'plain': '  ', 'synced': '', 'curiosities': 5}), isNull);
    expect(TextEntry.tryParse({'ref': _ref(), 'curiosities': 'one'}), isNotNull);
  });

  test('texts() sends library rows (kind 0) only: a streamed row with lyrics stays out', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final folder = await db.into(db.folders).insert(FoldersCompanion.insert(path: '/m', addedAt: 1));
    Future<void> add(String name, int kind, {String? plain, String? synced, String? curiosities}) => db.into(db.tracks).insert(
      TracksCompanion.insert(
        path: kind == 0 ? '/m/$name.mp3' : 'stream:youtube:$name', title: name, albumKey: 'k', format: 'mp3',
        sizeBytes: 1, mtimeMs: 1, addedAt: 1, kind: Value(kind), folderId: Value(kind == 0 ? folder : null),
        lyricsPlain: Value(plain), lyricsSynced: Value(synced), curiosities: Value(curiosities),
      ),
    );
    await add('local', 0, plain: 'words');
    await add('curious', 0, curiosities: 'fact');
    await add('empty', 0);
    await add('streamed', 2, plain: 'words', synced: '[00:01.00]w');
    final page = await PlaylistSyncRepository(db).texts(0);
    expect([for (final t in page.texts) (t.ref.title, t.plain, t.synced, t.curiosities)], [
      ('local', 'words', null, null),
      ('curious', null, null, 'fact'),
    ]);
    expect(page.next, isNull);
  });
}
