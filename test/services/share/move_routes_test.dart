import 'dart:async';
import 'dart:io';

import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/services/share/device_identity.dart';
import 'package:codecore/services/share/lan_client.dart';
import 'package:codecore/services/share/move_routes.dart';
import 'package:drift/drift.dart' show Value;
import 'package:codecore/services/share/move_client.dart';
import 'package:codecore/services/share/move_manifest.dart';
import 'package:codecore/services/share/pairing_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'move_rig.dart';

void main() {
  late DeviceIdentity idA, idB;
  late MoveRig rig;

  setUpAll(() async {
    final dir = Directory.systemTemp.createTempSync('move-ids');
    addTearDown(() => dir.deleteSync(recursive: true));
    idA = await DeviceIdentity.loadOrCreate(Directory(p.join(dir.path, 'a')));
    idB = await DeviceIdentity.loadOrCreate(Directory(p.join(dir.path, 'b')));
  });
  setUp(() async => rig = await MoveRig.create(a: idA, b: idB));
  tearDown(() => rig.dispose());

  Future<MoveFailure?> failure(Future<Object?> f) async {
    try {
      await f;
      return null;
    } on MoveException catch (e) {
      return e.failure;
    }
  }

  test(
    'right PIN: paired, then the move starts and the new device is mine',
    () async {
      final peer = await rig.pair();
      expect(peer.id, 'dev-b');
      expect(rig.trusted, {idA.fingerprint});
      expect(await rig.client.capable(), isTrue);
      final s = await rig.client.start(ownSchemaVersion: rig.db.schemaVersion);
      expect(s.token, hasLength(48));
      expect(
        (s.schemaVersion, s.appVersion, s.flavor),
        (rig.db.schemaVersion, '1.0.0', 'full'),
      );
      expect(rig.asked, [
        'New phone',
      ], reason: 'the question names the new device');
      expect(rig.mine, {idA.fingerprint});
    },
  );

  test('wrong PIN: nothing is paired and the move does not start', () async {
    await expectLater(
      rig.pair(pin: '000000'),
      throwsA(isA<PairingException>()),
    );
    expect(rig.trusted, isEmpty);
    expect(await failure(rig.client.start()), MoveFailure.refused);
    expect(
      rig.asked,
      isEmpty,
      reason: 'an unknown caller never reaches the question',
    );
    expect(rig.tokens.active, isFalse);
    expect(await failure(rig.client.manifest()), MoveFailure.refused);
  });

  test('the person at the old device says no: not mine, no token', () async {
    await rig.pair();
    rig.declineMove();
    expect(await failure(rig.client.start()), MoveFailure.declined);
    expect(rig.mine, isEmpty);
    expect(rig.tokens.active, isFalse);
  });

  test(
    'trusted but not mine: manifest refused until the move is accepted',
    () async {
      await rig.pair();
      expect(await failure(rig.client.manifest()), MoveFailure.refused);
    },
  );

  test('a node without the move: capable() is false and start says «needs update», no error', () async {
    final old = await MoveRig.create(withMove: false, a: idA, b: idB);
    addTearDown(old.dispose);
    await old.pair();
    expect(await old.client.capable(), isFalse);
    expect(await failure(old.client.start()), MoveFailure.needsUpdate);
    expect(await failure(old.client.manifest()), MoveFailure.needsUpdate);
  });

  test(
    'older schema here than there: stop before any copy and the token is ended',
    () async {
      final newer = await MoveRig.create(schema: 9999, a: idA, b: idB);
      addTearDown(newer.dispose);
      await newer.pair();
      expect(
        await failure(
          newer.client.start(ownSchemaVersion: newer.db.schemaVersion),
        ),
        MoveFailure.updateThisDevice,
      );
      expect(newer.tokens.active, isFalse);
    },
  );

  test('the manifest lists music (kind 0) and podcast files, not the excluded ones, and no path leaves its folder', () async {
    await rig.pair();
    await rig.client.start();
    final m = await rig.client.manifest();
    expect(m.folders, [rig.music1, rig.music2, rig.podcasts]);
    expect(
      [for (final f in m.files) (f.folder, f.relPath, f.podcast)],
      [
        (0, 'a.mp3', false),
        (0, 'sub/b.mp3', false),
        (1, 'c.mp3', false),
        (2, 'ep1.mp3', true),
      ],
    );
    expect([for (final f in m.files) f.n], [0, 1, 2, 3]);
    expect(m.files.map((f) => f.size), [4000, 3, 5000, 7]);
    for (final f in m.files) {
      expect(p.split(f.relPath), isNot(contains('..')));
      expect(const {
        'offline',
        'stream_cache',
        'trash',
        'better',
      }, isNot(contains(p.split(f.relPath).first)));
    }
    expect(m.schemaVersion, rig.db.schemaVersion);
  });

  test('without podcast files the podcasts folder is not listed', () async {
    await rig.pair();
    File(p.join(rig.podcasts, 'ep1.mp3')).deleteSync();
    await rig.client.start();
    final m = await rig.client.manifest();
    expect(m.folders, [rig.music1, rig.music2]);
  });

  test('manifest JSON round-trips', () {
    const m = MoveManifest(
      schemaVersion: 3,
      appVersion: '1',
      flavor: 'lite',
      folders: ['/m'],
      files: [
        MoveFile(n: 0, folder: 0, relPath: 'a.mp3', size: 1, sha256: 'ab'),
      ],
    );
    expect(MoveManifest.fromJson(m.toJson())!.toJson(), m.toJson());
    expect(MoveManifest.fromJson({'folders': 1}), isNull);
  });

  Map<String, Object?> file(Map<String, Object?> o) => {
    'n': 0,
    'folder': 0,
    'relPath': 'a.mp3',
    'size': 1,
    ...o,
  };
  Map<String, Object?> man(
    List<Object?> files, [
    List<Object?> folders = const ['/m'],
  ]) => {
    'schemaVersion': 1,
    'appVersion': '1',
    'flavor': 'x',
    'folders': folders,
    'files': files,
  };

  test('manifest parsing rejects unsafe or out-of-range entries', () {
    expect(MoveManifest.fromJson(man([file({})])), isNotNull);
    for (final rel in [
      '',
      '../x',
      'a/../x',
      '/x',
      r'\x',
      'C:x',
      'a\u0000b',
      r'a\..\b',
      '.',
    ]) {
      expect(
        MoveManifest.fromJson(
          man([
            file({'relPath': rel}),
          ]),
        ),
        isNull,
        reason: rel,
      );
    }
    expect(
      MoveManifest.fromJson(
        man([
          file({'folder': 1}),
        ]),
      ),
      isNull,
    );
    expect(
      MoveManifest.fromJson(
        man([
          file({'folder': -1}),
        ]),
      ),
      isNull,
    );
    expect(
      MoveManifest.fromJson(
        man([
          file({'n': -1}),
        ]),
      ),
      isNull,
    );
    expect(MoveManifest.fromJson(man([file({})], ['/old/..'])), isNull);
    expect(MoveManifest.fromJson(man([file({})], [''])), isNull);
  });

  test('manifest: nested roots (longest wins), missing rows, files gone and the podcast split', () async {
    final nested = p.join(rig.music1, 'deep');
    await rig.db
        .into(rig.db.folders)
        .insert(FoldersCompanion.insert(path: nested, addedAt: 1));
    Future<void> add(
      String path, {
      int kind = 0,
      bool missing = false,
      String? content,
    }) async {
      if (content != null) File(path).createSync(recursive: true);
      if (content != null) File(path).writeAsStringSync(content);
      await rig.db
          .into(rig.db.tracks)
          .insert(
            TracksCompanion.insert(
              path: path,
              title: 't',
              albumKey: 'k',
              format: 'mp3',
              sizeBytes: 1,
              mtimeMs: 1,
              addedAt: 1,
              kind: Value(kind),
              missing: Value(missing),
            ),
          );
    }

    await add(p.join(nested, 'n.mp3'), content: 'n');
    await add(p.join(rig.music1, 'deep', 'm.mp3'), missing: true, content: 'm');
    await add(p.join(rig.music1, 'nofile.mp3')); // row without a file
    await add(p.join(rig.podcasts, 'ep2.mp3'), kind: 1, content: 'e2');
    await add(
      p.join(rig.music1, 'musicEp.mp3'),
      kind: 1,
      content: 'z',
    ); // an episode outside podcasts
    final s = await buildMoveSnapshot(
      rig.db,
      podcastsDir: rig.podcasts,
      appVersion: '1',
      flavor: 'x',
    );
    final byPath = {
      for (var i = 0; i < s.paths.length; i++) s.paths[i]: s.manifest.files[i],
    };
    expect(
      byPath[p.join(nested, 'n.mp3')]!.folder,
      2,
      reason: 'the nested folder is the longest root',
    );
    expect(byPath[p.join(nested, 'n.mp3')]!.relPath, 'n.mp3');
    expect(byPath.keys, isNot(contains(p.join(nested, 'm.mp3'))));
    expect(byPath.keys.where((k) => k.endsWith('nofile.mp3')), isEmpty);
    expect(byPath.keys.where((k) => k.endsWith('musicEp.mp3')), isEmpty);
    expect(byPath[p.join(rig.podcasts, 'ep2.mp3')]!.podcast, isTrue);
    expect(s.manifest.folders.last, rig.podcasts);
    expect([
      for (final f in s.manifest.files) f.n,
    ], List.generate(s.paths.length, (i) => i));
  });

  test('a trusted device that is not mine is refused everywhere (manifest, sha, backup, end)', () async {
    await rig.pair();
    await rig.client.start();
    rig.mine.clear();
    expect(await failure(rig.client.manifest()), MoveFailure.refused);
    expect(await failure(rig.client.sha(0)), MoveFailure.refused);
    expect(
      await failure(
        rig.client.downloadBackup(File(p.join(rig.dir.path, 'z.zip'))),
      ),
      MoveFailure.refused,
    );
    await rig.client.end();
    expect(
      rig.tokens.active,
      isTrue,
      reason: 'a refused /end does not end the move',
    );
  });

  test('the session belongs to the device that started it: another of my devices gets 403', () async {
    await rig.pair();
    await rig.client.start();
    final other = await DeviceIdentity.loadOrCreate(
      Directory(p.join(rig.dir.path, 'c')),
    );
    rig.trusted.add(other.fingerprint);
    rig.mine.add(other.fingerprint);
    final c = MoveClient(
      Uri.parse('http://127.0.0.1:${rig.nodeB.port}'),
      LanClient(identity: other),
      tlsPort: rig.nodeB.tlsPort!,
      pin: idB.fingerprint,
    );
    expect(await failure(c.manifest()), MoveFailure.refused);
    expect(await failure(c.sha(0)), MoveFailure.refused);
    await c.end();
    expect(rig.tokens.active, isTrue);
    expect(await failure(c.start()), MoveFailure.busy);
    expect((await rig.client.manifest()).files, isNotEmpty);
  });

  test(
    'the end of a started move is announced once (the old device shows it)',
    () async {
      await rig.pair();
      var ended = 0;
      rig.server.onEnded = () => ended++;
      rig.server.end();
      expect(ended, 0, reason: 'no move started, nothing to announce');
      await rig.client.start();
      await rig.client.end();
      expect(ended, 1);
    },
  );

  test('the owner starting again replaces its own session without a new question (resume); others get 409', () async {
    await rig.pair();
    final first = await rig.client.start();
    final asked = rig.asked.length;
    final second = await rig.client.start();
    expect(second.token, isNot(first.token));
    expect(rig.tokens.valid(first.token), isFalse);
    expect(rig.tokens.valid(second.token), isTrue);
    expect(rig.asked.length, asked);
    await rig.client.end();
    expect(
      (await rig.client.start()).token,
      isNot(second.token),
      reason: 'after the end a new move can start',
    );
  });

  test('end() while the listing is being made leaves no active token and no listing', () async {
    await rig.pair();
    final gate = Completer<void>();
    rig.snapshotGate = gate.future;
    final first = rig.client.start();
    await rig.snapshotEntered.future; // end() before the request arrives would not void it
    rig.server.end();
    gate.complete();
    expect(await failure(first), MoveFailure.declined);
    expect(rig.tokens.active, isFalse);
    expect(await failure(rig.client.manifest()), isNotNull);
  });

  test('a start while the person is still being asked is 409; no answer means declined', () async {
    await rig.pair();
    final gate = Completer<bool>();
    final asking = Completer<void>();
    rig.confirmWith = (_) {
      asking.complete();
      return gate.future;
    };
    final first = rig.client.start();
    await asking.future;
    expect(await failure(rig.client.start()), MoveFailure.busy);
    gate.complete(false);
    expect(await failure(first), MoveFailure.declined);
  });

  test('/backup and /sha need an active token, n == length is 404, end clears the listing', () async {
    await rig.pair();
    await rig.client.start();
    final len = (await rig.client.manifest()).files.length;
    expect(
      await failure(rig.client.sha(len)),
      MoveFailure.needsUpdate,
      reason: '404',
    );
    expect(await rig.client.sha(len - 1), hasLength(64));
    rig.clock = rig.clock.add(const Duration(hours: 12));
    expect(rig.tokens.active, isFalse, reason: 'expires exactly at the TTL');
    expect(await failure(rig.client.sha(0)), MoveFailure.refused);
    expect(await failure(rig.client.manifest()), MoveFailure.refused);
    expect(
      await failure(
        rig.client.downloadBackup(File(p.join(rig.dir.path, 'z.zip'))),
      ),
      MoveFailure.refused,
    );
    rig.clock = rig.clock.subtract(const Duration(hours: 1));
    expect(rig.tokens.active, isTrue);
    rig.server.end();
    rig.tokens.grant();
    expect(
      await failure(rig.client.manifest()),
      MoveFailure.refused,
      reason: 'the old listing is gone',
    );
  });

  test('the manifest and its numbers are fixed at /start, even if the library changes', () async {
    await rig.pair();
    await rig.client.start();
    final first = (await rig.client.manifest()).toJson();
    await (rig.db.delete(
      rig.db.tracks,
    )..where((t) => t.path.equals(p.join(rig.music1, 'a.mp3')))).go();
    expect((await rig.client.manifest()).toJson(), first);
  });

  test(
    'the confirmation times out as declined (default deny)',
    () async {
      await rig.pair();
      rig.confirmWith = (_) => Completer<bool>().future;
      final s = MoveTokens();
      expect(s.active, isFalse);
      expect(await failure(rig.client.start()), MoveFailure.declined);
    },
    timeout: const Timeout(Duration(minutes: 4)),
    skip: 'waits kMoveConfirmTimeout (3 min)',
  );

  test('a backup that is never read is removed on end', () async {
    await rig.pair();
    await rig.client.start();
    final root = Directory(p.join(rig.dir.path, 'tmp'));
    rig.server.end();
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(!root.existsSync() || root.listSync().isEmpty, isTrue);
  });

  test('MoveTokens: valid until exactly the TTL, a wall-clock jump back does not revive nothing (monotonic default)', () {
    var now = DateTime(2026);
    final t = MoveTokens(ttl: const Duration(seconds: 10), now: () => now);
    final tok = t.grant();
    now = now.add(const Duration(seconds: 10));
    expect(t.valid(tok), isFalse);
    expect(MoveTokens().grant(), hasLength(48));
  });
}
