import 'dart:convert';
import 'dart:io';

import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/playlist_sync_repository.dart';
import 'package:codecore/data/sync/collection_sync.dart';
import 'package:codecore/services/share/lan_client.dart';
import 'package:codecore/services/share/sync_client.dart';
import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

// Task 259.2: the `/sync/collections` answer of 1.9.0, with `tags` and `tagged` filled, read by today's client.

/// Answers from memory: no socket.
class _Peer extends LanClient {
  _Peer(this.body);

  final Map<String, dynamic> body;

  @override
  Future<SecureReply> secureGet(String host, int tlsPort, String path, {String? pin, Duration? receiveTimeout}) async =>
      SecureReply(200, body, pin);

  @override
  Future<SecureReply> securePost(String host, int tlsPort, String path, Map<String, Object?> body,
          {String? pin, Duration? receiveTimeout}) async =>
      SecureReply(200, const {'texts': <Object>[]}, pin);
}

Map<String, dynamic> _wire() =>
    jsonDecode(File('test/fixtures/wire/1.9.0/sync/collections.json').readAsStringSync()) as Map<String, dynamic>;

Future<SyncSide> _read(Map<String, dynamic> body) => SyncClient(_Peer(body)).collections('h', 1, pin: 'fp', mine: true);

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  test('the answer with labels is read without error', () async {
    final side = await _read(_wire());
    expect(side.favorites.length, 2);
    expect(side.streams.length, 1);
    expect(side.tombstones.length, 1);
    expect(side.tables.plays.length, 1);
  });

  // Flipped by F-1666 (fase 260)
  test('the labels of the other device are written here', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final folder = await db.into(db.folders).insert(FoldersCompanion.insert(path: '/test/music', addedAt: 1));
    await db.into(db.tracks).insert(TracksCompanion.insert(
        path: '/test/music/Artist/Album/01 One.mp3', title: 'One', artist: const Value('Test Artist'), albumKey: 'k', format: 'mp3',
        sizeBytes: 1, mtimeMs: 1, addedAt: 1, durationMs: const Value(201000), folderId: Value(folder)));
    final sync = PlaylistSyncRepository(db);
    final plan = await sync.plan([], await _read(_wire()), resolver: await sync.resolver(), settings: {}, mine: true, history: true);
    await sync.apply(plan, applyCollections: true);
    Future<List<String>> lines(String sql) async => [for (final r in await db.customSelect(sql).get()) r.data.values.join('|')];
    expect(await lines('SELECT name, color FROM user_tags ORDER BY name'), ['Calm|null', 'Gym|3']);
    expect(await lines('SELECT u.name FROM track_tags x JOIN user_tags u ON u.id = x.tag_id ORDER BY u.name'), ['Calm', 'Gym']);
  });

  // Never flipped: a 1.9.x needs both lists, which is why an empty list stays on the wire (F-1665).
  for (final key in ['tags', 'tagged']) {
    test('an answer without `$key` fails the sync', () async {
      await expectLater(
        _read(_wire()..remove(key)),
        throwsA(isA<SyncException>().having((e) => e.error, 'error', SyncError.failed)),
      );
    });
  }
}
