import 'dart:convert';
import 'dart:io';

import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/credits_repository.dart';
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

  test('credits and details are read and written back; unknown keys are ignored', () {
    final j = {
      'ref': _ref(),
      'plain': 'x',
      'credits': [
        {'name': 'Ann', 'role': 'producer', 'source': 'deezer'},
        'junk',
      ],
      'details': {'label': 'L', 'bpm': 120},
      'lyricsLines': 'k',
    };
    final e = TextEntry.tryParse(j)!;
    expect([for (final c in e.credits) c.name], ['Ann']);
    expect(e.details!.label, 'L');
    expect(e.toJson().keys.toSet(), {'ref', 'plain', 'credits', 'details'});
    final back = TextEntry.tryParse(jsonDecode(jsonEncode(e.toJson())))!;
    expect(back.credits.single.role, 'producer');
  });

  test('credits are capped, details of the wrong type are dropped', () {
    final many = [for (var i = 0; i < 300; i++) {'name': 'N$i', 'role': 'writer', 'source': 'deezer'}];
    expect(TextEntry.tryParse({'ref': _ref(), 'credits': many})!.credits, hasLength(200));
    expect(TextEntry.tryParse({'ref': _ref(), 'details': 'd', 'credits': 'c'}), isNull);
    expect(TextEntry.tryParse({'ref': _ref(), 'details': <String, Object?>{}}), isNull);
  });

  test('an entry with no text, credit or detail is dropped', () {
    expect(TextEntry.tryParse({'ref': _ref()}), isNull);
    expect(TextEntry.tryParse({'ref': _ref(), 'plain': '  ', 'synced': '', 'curiosities': 5}), isNull);
    expect(TextEntry.tryParse({'ref': _ref(), 'curiosities': 'one'}), isNotNull);
  });

  test('texts() sends library rows and saved streamed rows: unsaved ones stay out, credits alone are enough', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final folder = await db.into(db.folders).insert(FoldersCompanion.insert(path: '/m', addedAt: 1));
    Future<int> add(String name, int kind, {String? plain, String? synced, String? curiosities, bool saved = false}) => db.into(db.tracks).insert(
      TracksCompanion.insert(
        path: kind == 0 ? '/m/$name.mp3' : 'stream:youtube:$name', title: name, albumKey: 'k', format: 'mp3',
        sizeBytes: 1, mtimeMs: 1, addedAt: 1, kind: Value(kind), folderId: Value(kind == 0 ? folder : null),
        lyricsPlain: Value(plain), lyricsSynced: Value(synced), curiosities: Value(curiosities), saved: Value(saved),
      ),
    );
    await add('local', 0, plain: 'words');
    await add('curious', 0, curiosities: 'fact');
    await add('empty', 0);
    final credited = await add('credited', 0);
    final savedStream = await add('abcdefghijk', 2, plain: 'w', saved: true);
    final savedCredited = await add('bcdefghijkl', 2, saved: true);
    await add('cdefghijklm', 2, plain: 'words', synced: '[00:01.00]w');
    final dbCredits = CreditsRepository(db);
    final c = TrackCreditsCompanion.insert(trackId: 0, name: 'Ann', nameKey: 'ann', role: 'producer', source: 'deezer');
    await dbCredits.saveCredits(credited, [c]);
    await dbCredits.saveCredits(savedCredited, [c]);
    final page = await PlaylistSyncRepository(db).texts(0);
    expect([for (final t in page.texts) (t.ref.title, t.plain, t.curiosities, t.credits.length, t.ref.streamKey != null)], [
      ('local', 'words', null, 0, false),
      ('curious', null, 'fact', 0, false),
      ('abcdefghijk', 'w', null, 0, true),
      ('credited', null, null, 1, false),
      ('bcdefghijkl', null, null, 1, true),
    ]);
    expect(savedStream, isPositive);
    expect(page.next, isNull);
  });

  test('credits-only rows come after the text rows; the cursor only grows and every row is read once', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final folder = await db.into(db.folders).insert(FoldersCompanion.insert(path: '/m', addedAt: 1));
    Future<int> add(String name, {String? plain}) => db.into(db.tracks).insert(
      TracksCompanion.insert(
        path: '/m/$name.mp3', title: name, albumKey: 'k', format: 'mp3', sizeBytes: 1, mtimeMs: 1, addedAt: 1,
        folderId: Value(folder), lyricsPlain: Value(plain),
      ),
    );
    final only = <int>[];
    for (var i = 0; i < kTextsPerPage + 3; i++) {
      only.add(await add('c$i')); // the lowest ids: credits only
    }
    for (var i = 0; i < kTextsPerPage; i++) {
      await add('t$i', plain: 'w'); // exactly one full page of texts
    }
    await db.batch((b) => b.insertAll(db.trackCredits, [
      for (final id in only) TrackCreditsCompanion.insert(trackId: id, name: 'Ann', nameKey: 'ann', role: 'p', source: 'd'),
    ]));
    final repo = PlaylistSyncRepository(db);
    // A client that only checks «next > after», as a 1.9.0 one does.
    var after = 0;
    final titles = <String>[], sizes = <int>[];
    while (true) {
      final page = await repo.texts(after);
      sizes.add(page.texts.length);
      titles.addAll([for (final t in page.texts) t.ref.title]);
      final next = page.next;
      if (next == null) break;
      expect(next, greaterThan(after));
      after = next;
    }
    expect(titles, hasLength(kTextsPerPage * 2 + 3));
    expect(titles.toSet(), hasLength(titles.length), reason: 'each row once');
    expect(titles.take(kTextsPerPage).every((t) => t.startsWith('t')), isTrue, reason: 'the first full page holds only texts');
    expect(sizes, [kTextsPerPage, kTextsPerPage, 3], reason: 'a full text page, then the credits-only rows in pages of their own');
    expect((await repo.texts(kCreditsOnlyBase + (1 << 30))).texts, isEmpty);
  });

  test('a short text page is filled with credits-only rows; with none the list ends there', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final folder = await db.into(db.folders).insert(FoldersCompanion.insert(path: '/m', addedAt: 1));
    Future<int> add(String name, {String? plain}) => db.into(db.tracks).insert(
      TracksCompanion.insert(
        path: '/m/$name.mp3', title: name, albumKey: 'k', format: 'mp3', sizeBytes: 1, mtimeMs: 1, addedAt: 1,
        folderId: Value(folder), lyricsPlain: Value(plain),
      ),
    );
    final c = await add('c');
    await add('t', plain: 'w');
    final repo = PlaylistSyncRepository(db);
    expect((await repo.texts(0)).texts, hasLength(1));
    expect((await repo.texts(0)).next, isNull);
    await CreditsRepository(db).saveCredits(c, [TrackCreditsCompanion.insert(trackId: 0, name: 'A', nameKey: 'a', role: 'p', source: 'd')]);
    final page = await repo.texts(0);
    expect([for (final t in page.texts) t.ref.title], ['t', 'c']);
    expect(page.next, isNull);
  });
}
