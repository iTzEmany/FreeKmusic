import 'dart:io';

import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/device_inventory_repository.dart';
import 'package:codecore/data/repositories/playlist_sync_repository.dart';
import 'package:codecore/data/repositories/track_repository.dart';
import 'package:codecore/services/share/device_identity.dart';
import 'package:codecore/services/share/lan_client.dart';
import 'package:codecore/services/share/offer_node.dart';
import 'package:codecore/services/share/offers.dart';
import 'package:codecore/services/share/sync_client.dart';
import 'package:codecore/services/share/sync_routes.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import '../../support/temp_dir.dart';
import 'package:codecore/data/repositories/track_write_repository.dart';

// Two in-memory nodes over the real HTTPS routes: B holds music, A learns what B has (D-796).

Future<int> _folder(AppDatabase db, String root) =>
    db.into(db.folders).insert(FoldersCompanion.insert(path: root, addedAt: 1));

TracksCompanion _t(String root, int folder, String file, String title) => TracksCompanion.insert(
      path: p.join(root, file),
      title: title,
      albumKey: 'k',
      format: 'mp3',
      sizeBytes: 1,
      mtimeMs: 1,
      addedAt: 1,
      artist: Value('Art $title'),
      durationMs: const Value(180000),
      folderId: Value(folder),
    );

void main() {
  late DeviceIdentity idA, idB;
  late AppDatabase dbA, dbB;
  OfferNode? node;

  final idsDir = tempDirAll('sync-inv');
  setUpAll(() async {
    final dir = idsDir();
    idA = await DeviceIdentity.loadOrCreate(Directory(p.join(dir.path, 'a')));
    idB = await DeviceIdentity.loadOrCreate(Directory(p.join(dir.path, 'b')));
  });

  setUp(() async {
    dbA = AppDatabase(NativeDatabase.memory());
    dbB = AppDatabase(NativeDatabase.memory());
    // Same files under other roots; 'd' is a renamed copy (same tags, another file name).
    final fa = await _folder(dbA, '/devA/Music'), fb = await _folder(dbB, '/devB/Music');
    await TrackWriteRepository(dbA).upsertBatch([
      _t('/devA/Music', fa, 'a.mp3', 'a'),
      _t('/devA/Music', fa, 'd_copy.mp3', 'd'),
      _t('/devA/Music', fa, 'only_here.mp3', 'only here'),
    ]);
    await TrackWriteRepository(dbB).upsertBatch([
      _t('/devB/Music', fb, 'a.mp3', 'a'),
      _t('/devB/Music', fb, 'd.mp3', 'd'),
      _t('/devB/Music', fb, 'only_there.mp3', 'only there'),
    ]);
  });

  tearDown(() async {
    await node?.stop();
    node = null;
    await dbA.close();
    await dbB.close();
  });

  Future<void> startB({bool withRoute = true, bool mine = true}) async {
    final sync = PlaylistSyncRepository(dbB);
    node = OfferNode(
      OfferService(deviceId: 'b', deviceName: 'B', allowLoopback: true),
      allowLoopback: true,
      identity: idB,
      secureRoutes: {
        '/sync': buildSyncRouter(
          export: sync.export,
          exportInventory: withRoute ? sync.inventory : null,
          exportFavorites: sync.favorites,
          exportStreams: sync.streams,
          exportTombstones: sync.tombstones,
          exportSettings: () async => {},
          exportPlays: sync.plays,
          exportTags: sync.tags,
          exportExcluded: sync.excluded,
          exportTexts: sync.texts,
          isTrusted: (fp) => fp == idA.fingerprint,
          isMine: (fp) => mine && fp == idA.fingerprint,
          onWant: (host, fp, req) async => 0,
        ).call,
      },
    );
    await node!.start();
  }

  SyncClient client() => SyncClient(LanClient(identity: idA));

  test('the inventory of the other device is received and saved; a renamed copy and another root are recognised', () async {
    await startB();
    final refs = await client().inventory('127.0.0.1', node!.tlsPort!, pin: idB.fingerprint);
    expect(refs, hasLength(3));
    final sync = PlaylistSyncRepository(dbA);
    final n = await DeviceInventoryRepository(dbA).replace('b', 'B', refs!, await sync.resolver());
    expect(n, 2, reason: 'a (other root) and d (renamed file) match; the track only B has is dropped');
    final titles = [
      for (final r in await dbA.select(dbA.deviceTracks).get()) (await TrackRepository(dbA).getById(r.trackId))!.title,
    ]..sort();
    expect(titles, ['a', 'd']);
    expect((await DeviceInventoryRepository(dbA).watchDevices().first).single.total, 3);
  });

  test('a node without the route: no inventory, the rest of the sync still works', () async {
    await startB(withRoute: false);
    expect(await client().inventory('127.0.0.1', node!.tlsPort!, pin: idB.fingerprint), isNull);
    expect(await client().playlists('127.0.0.1', node!.tlsPort!, pin: idB.fingerprint), isEmpty);
    expect(await dbA.select(dbA.deviceInventories).get(), isEmpty);
  });

  test('a peer that does not take this device for its own sends no inventory', () async {
    await startB(mine: false);
    expect(await client().inventory('127.0.0.1', node!.tlsPort!, pin: idB.fingerprint), isNull);
  });

  test('a device that is not trusted gets 403 on /sync/inventory', () async {
    await startB();
    final dir = tempDir('sync-inv-x');
    final stranger = await DeviceIdentity.loadOrCreate(Directory(p.join(dir.path, 'x')));
    final r = await LanClient(identity: stranger).secureGet('127.0.0.1', node!.tlsPort!, '/sync/inventory', pin: idB.fingerprint);
    expect(r.status, 403);
  });

  Future<Object?> bad(Map<String, dynamic> body) async {
    try {
      return await SyncClient(_Fixed(body)).inventory('h', 1, pin: 'fp');
    } on Object catch (e) {
      return e;
    }
  }

  test('a wrong version is no inventory; a malformed or over-cap entry is skipped, never a TypeError', () async {
    expect(await bad({'v': 2, 'tracks': []}), isNull);
    expect(await bad({'tracks': []}), isNull);
    for (final t in [
      {'title': 5},
      {'folder': 5},
      {'durationMs': 'x'},
      {'title': 't', 'artist': 'a' * 600},
    ]) {
      final r = await bad({'v': 1, 'tracks': [t, {'title': 'ok'}]});
      expect((r! as List).length, 1, reason: '$t: only the bad entry is skipped');
    }
    final r = await bad({'v': 1, 'tracks': ['junk', {'title': 'ok'}]});
    expect((r! as List).length, 1, reason: 'a non-map entry is skipped');
  });
}

/// A peer that answers every GET with [body].
class _Fixed extends LanClient {
  _Fixed(this.body);

  final Map<String, dynamic> body;

  @override
  Future<SecureReply> secureGet(String host, int tlsPort, String path, {String? pin, Duration? receiveTimeout}) async =>
      SecureReply(200, body, null);
}
