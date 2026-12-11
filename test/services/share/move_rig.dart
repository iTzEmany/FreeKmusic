import 'dart:async';
import 'dart:io';

import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/services/backup/backup_service.dart';
import 'package:codecore/services/share/device_identity.dart';
import 'package:codecore/services/share/lan_client.dart';
import 'package:codecore/services/share/move_client.dart';
import 'package:codecore/services/share/move_manifest.dart';
import 'package:codecore/services/share/move_routes.dart';
import 'package:codecore/services/share/offer_node.dart';
import 'package:codecore/services/share/offers.dart';
import 'package:codecore/services/share/pairing.dart';
import 'package:codecore/services/share/pairing_client.dart';
import 'package:flutter_test/flutter_test.dart' show addTearDown;
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import '../../support/temp_dir.dart';


/// Two in-memory nodes of the move: B is the old device (real library DB over temp files), A the new one.
class MoveRig {
  MoveRig._();

  late final Directory dir;
  late final DeviceIdentity idA, idB;
  late final AppDatabase db;
  late final String music1, music2, podcasts;
  late final MoveServer server;
  late final PairingServer pairing;
  late OfferNode nodeB;
  late MoveClient client;
  late LanClient lan;

  final trusted = <String>{}, mine = <String>{};
  final asked = <String>[];
  DateTime clock = DateTime(2026, 12, 2, 12);
  var _confirmOk = true;
  Future<bool> Function(String)? confirmWith;

  /// When set, the listing of /start waits for it.
  Future<void>? snapshotGate;

  /// Completes when the server's /start enters the listing (before it waits for [snapshotGate]).
  final snapshotEntered = Completer<void>();

  static Future<MoveRig> create({bool withMove = true, int? schema, DeviceIdentity? a, DeviceIdentity? b, Duration? confirmTimeout}) async {
    final r = MoveRig._();
    r.dir = tempDir('move-rig');
    Future<DeviceIdentity> id(String n) => DeviceIdentity.loadOrCreate(Directory(p.join(r.dir.path, n)));
    r.idA = a ?? await id('a');
    r.idB = b ?? await id('b');
    r.db = AppDatabase(NativeDatabase.memory());
    r.music1 = p.join(r.dir.path, 'Musica');
    r.music2 = p.join(r.dir.path, 'Altra');
    Directory(r.music1).createSync();
    Directory(r.music2).createSync();
    r.podcasts = p.join(r.dir.path, 'podcasts');
    for (final f in [r.music1, r.music2]) {
      await r.db.into(r.db.folders).insert(FoldersCompanion.insert(path: f, addedAt: 1));
    }
    Future<void> track(String path, {int kind = 0, bool missing = false, bool ignored = false, String? content}) async {
      if (content != null) {
        File(path)
          ..createSync(recursive: true)
          ..writeAsStringSync(content);
      }
      await r.db.into(r.db.tracks).insert(TracksCompanion.insert(
            path: path,
            title: p.basename(path),
            albumKey: 'k',
            format: 'mp3',
            sizeBytes: 1,
            mtimeMs: 1,
            addedAt: 1,
            kind: Value(kind),
            missing: Value(missing),
            ignored: Value(ignored),
          ));
    }

    await track(p.join(r.music1, 'a.mp3'), content: 'AAAA' * 1000);
    await track(p.join(r.music1, 'sub', 'b.mp3'), content: 'bbb');
    await track(p.join(r.music2, 'c.mp3'), content: 'c' * 5000);
    await track(p.join(r.podcasts, 'ep1.mp3'), kind: 1, content: 'episode');
    // What must never travel.
    await track(p.join(r.music1, 'hidden.mp3'), ignored: true, content: 'h');
    await track(p.join(r.music1, 'gone.mp3'), missing: true);
    await track(p.join(r.music1, 'offline', 'o.mp3'), content: 'o');
    await track(p.join(r.music1, 'stream_cache', 's.mp3'), content: 's');
    await track(p.join(r.dir.path, 'outside.mp3'), content: 'x');
    await track('yt:abc', kind: 2);

    SharedPreferences.setMockInitialValues({
      'theme': 'oled',
      'deviceId': 'dev-b',
      'deviceName': 'Old PC',
      'trustedDevices': '[{"id":"x"}]',
      'jamFriends': '[]',
    });
    final prefs = await SharedPreferences.getInstance();
    final covers = Directory(p.join(r.dir.path, 'covers'))..createSync();
    final service = BackupService(
      db: r.db,
      prefs: prefs,
      coversDir: covers,
      downloadsFile: File(p.join(r.dir.path, 'none.json')),
      deviceId: 'dev-b',
      now: () => DateTime(2026, 12, 2),
    );
    r.backupService = service;
    r.tokens = MoveTokens(now: () => r.clock);
    r.server = MoveServer(
      isTrusted: r.trusted.contains,
      isMine: r.mine.contains,
      markMine: r.mine.add,
      nameOf: (_) => 'New phone',
      confirm: (name) async {
        r.asked.add(name);
        return r.confirmWith != null ? r.confirmWith!(name) : r._confirmOk;
      },
      snapshot: () async {
        if (!r.snapshotEntered.isCompleted) r.snapshotEntered.complete();
        await r.snapshotGate;
        return buildMoveSnapshot(r.db, podcastsDir: r.podcasts, appVersion: '1.0.0', flavor: 'full');
      },
      backup: (out) async {
        await service.createBackup(out);
      },
      tempDir: () => Directory(p.join(r.dir.path, 'tmp')).create().then((d) => d.createTemp('move-tmp')),
      appVersion: '1.0.0',
      flavor: 'full',
      schemaVersion: schema ?? r.db.schemaVersion,
      tokens: r.tokens,
      confirmTimeout: confirmTimeout ?? kMoveConfirmTimeout,
    );
    r.pairing = PairingServer(ownFingerprint: r.idB.fingerprint, ownId: 'dev-b', ownName: 'Old PC', now: () => r.clock)
      ..onRequest = r.shown.add
      ..onPaired = (req) => r.trusted.add(req.fingerprint);
    r.nodeB = OfferNode(
      OfferService(deviceId: 'dev-b', deviceName: 'Old PC', allowLoopback: true),
      allowLoopback: true,
      identity: r.idB,
      extraRoutes: {if (withMove) '/move': r.server.fileRouter},
      secureRoutes: {'/pair': r.pairing.buildRouter().call, if (withMove) '/move': r.server.secureRouter},
    );
    await r.nodeB.start();
    r.lan = LanClient(identity: r.idA);
    r.client = MoveClient(Uri.parse('http://127.0.0.1:${r.nodeB.port}'), r.lan, tlsPort: r.nodeB.tlsPort!, pin: r.idB.fingerprint);
    addTearDown(r.dispose); // LIFO: stops the node and closes the db before the dir (registered above) is deleted
    return r;
  }

  late BackupService backupService;
  late MoveTokens tokens;
  final shown = <PairRequest>[];

  void declineMove() => _confirmOk = false;

  /// A pairs with B with the PIN shown on B's screen (the person confirms on B).
  Future<PairedPeer> pair({String? pin}) {
    var settled = false;
    // accept() only works once /pair/confirm has run (pinOk): poll until it does, the pairing ends or the rig closes
    // (a fixed pause lost the race under load). It never throws, so nothing can escape after the test.
    Future<void> acceptWhenReady(String id) async {
      final end = DateTime.now().add(const Duration(seconds: 60));
      while (!settled && !_closed && DateTime.now().isBefore(end) && !pairing.accept(id)) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
    }

    return PairingClient(lan, idA, pollEvery: const Duration(milliseconds: 20))
        .pair(
          '127.0.0.1',
          nodeB.tlsPort!,
          ownId: 'dev-a',
          ownName: 'New phone',
          askPin: (_, _) async {
            final req = shown.last;
            unawaited(acceptWhenReady(req.id));
            return pin ?? req.pin;
          },
        )
        .whenComplete(() => settled = true);
  }

  var _closed = false;

  Future<void> dispose() async {
    if (_closed) return;
    _closed = true;
    await nodeB.stop();
    await db.close();
  }
}
