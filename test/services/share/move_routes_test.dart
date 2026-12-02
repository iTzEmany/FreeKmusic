import 'dart:io';

import 'package:codecore/services/share/device_identity.dart';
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

  test('right PIN: paired, then the move starts and the new device is mine', () async {
    final peer = await rig.pair();
    expect(peer.id, 'dev-b');
    expect(rig.trusted, {idA.fingerprint});
    expect(await rig.client.capable(), isTrue);
    final s = await rig.client.start(ownSchemaVersion: rig.db.schemaVersion);
    expect(s.token, hasLength(48));
    expect((s.schemaVersion, s.appVersion, s.flavor), (rig.db.schemaVersion, '1.0.0', 'full'));
    expect(rig.asked, ['New phone'], reason: 'the question names the new device');
    expect(rig.mine, {idA.fingerprint});
  });

  test('wrong PIN: nothing is paired and the move does not start', () async {
    await expectLater(rig.pair(pin: '000000'), throwsA(isA<PairingException>()));
    expect(rig.trusted, isEmpty);
    expect(await failure(rig.client.start()), MoveFailure.refused);
    expect(rig.asked, isEmpty, reason: 'an unknown caller never reaches the question');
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

  test('trusted but not mine: manifest refused until the move is accepted', () async {
    await rig.pair();
    expect(await failure(rig.client.manifest()), MoveFailure.refused);
  });

  test('a node without the move: capable() is false and start says «needs update», no error', () async {
    final old = await MoveRig.create(withMove: false, a: idA, b: idB);
    addTearDown(old.dispose);
    await old.pair();
    expect(await old.client.capable(), isFalse);
    expect(await failure(old.client.start()), MoveFailure.needsUpdate);
    expect(await failure(old.client.manifest()), MoveFailure.needsUpdate);
  });

  test('older schema here than there: stop before any copy and the token is ended', () async {
    final newer = await MoveRig.create(schema: 9999, a: idA, b: idB);
    addTearDown(newer.dispose);
    await newer.pair();
    expect(await failure(newer.client.start(ownSchemaVersion: newer.db.schemaVersion)), MoveFailure.updateThisDevice);
    expect(newer.tokens.active, isFalse);
  });

  test('the manifest lists music (kind 0) and podcast files, not the excluded ones, and no path leaves its folder', () async {
    await rig.pair();
    await rig.client.start();
    final m = await rig.client.manifest();
    expect(m.folders, [rig.music1, rig.music2, rig.podcasts]);
    expect([for (final f in m.files) (f.folder, f.relPath, f.podcast)], [
      (0, 'a.mp3', false),
      (0, 'sub/b.mp3', false),
      (1, 'c.mp3', false),
      (2, 'ep1.mp3', true),
    ]);
    expect([for (final f in m.files) f.n], [0, 1, 2, 3]);
    expect(m.files.map((f) => f.size), [4000, 3, 5000, 7]);
    for (final f in m.files) {
      expect(p.split(f.relPath), isNot(contains('..')));
      expect(const {'offline', 'stream_cache', 'trash', 'better'}, isNot(contains(p.split(f.relPath).first)));
    }
    expect(m.schemaVersion, rig.db.schemaVersion);
  });

  test('without podcast files the podcasts folder is not listed', () async {
    await rig.pair();
    await rig.client.start();
    File(p.join(rig.podcasts, 'ep1.mp3')).deleteSync();
    final m = await rig.client.manifest();
    expect(m.folders, [rig.music1, rig.music2]);
  });

  test('manifest JSON round-trips', () {
    const m = MoveManifest(schemaVersion: 3, appVersion: '1', flavor: 'lite', folders: ['/m'], files: [
      MoveFile(n: 0, folder: 0, relPath: 'a.mp3', size: 1, sha256: 'ab'),
    ]);
    expect(MoveManifest.fromJson(m.toJson())!.toJson(), m.toJson());
    expect(MoveManifest.fromJson({'folders': 1}), isNull);
  });
}
