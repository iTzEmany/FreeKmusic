import 'dart:convert';
import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:codecore/services/backup/backup_service.dart';
import 'package:codecore/services/share/device_identity.dart';
import 'package:codecore/services/share/move_client.dart';
import 'package:crypto/crypto.dart';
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
  setUp(() async {
    rig = await MoveRig.create(a: idA, b: idB);
    await rig.pair();
    await rig.client.start();
    await rig.client.manifest();
  });
  tearDown(() => rig.dispose());

  Future<List<int>> bytesOf(Stream<List<int>> s) async => [await for (final c in s) ...c];
  Future<int> statusOf(String path, {bool tls = false}) async {
    final c = HttpClient()..badCertificateCallback = (_, _, _) => true;
    try {
      final port = tls ? rig.nodeB.tlsPort : rig.nodeB.port;
      final r = await (await c.getUrl(Uri.parse('http${tls ? 's' : ''}://127.0.0.1:$port$path'))).close();
      await r.drain<void>();
      return r.statusCode;
    } finally {
      c.close(force: true);
    }
  }

  Future<MoveFailure?> failure(Future<Object?> f) async {
    try {
      await f;
      return null;
    } on MoveException catch (e) {
      return e.failure;
    }
  }

  test('the zip is the one of «Esporta backup» without device-bound keys, secrets and trusted devices', () async {
    final out = File(p.join(rig.dir.path, 'moved.zip'));
    await rig.client.downloadBackup(out);
    final expected = File(p.join(rig.dir.path, 'export.zip'));
    await rig.backupService.createBackup(expected.path);

    Map<String, List<int>> entries(File f) => {
          for (final e in ZipDecoder().decodeBytes(f.readAsBytesSync()).files)
            if (e.isFile) e.name: e.content as List<int>,
        };
    final got = entries(out), want = entries(expected);
    expect(got.keys.toSet(), want.keys.toSet());
    // `user_data.json` stamps its own creation time.
    Object? plain(List<int> b) => (jsonDecode(utf8.decode(b)) as Map)..remove('createdAt');
    for (final name in ['manifest.json', 'settings.json', 'user_data.json']) {
      expect(plain(got[name]!), plain(want[name]!), reason: name);
    }
    final settings = jsonDecode(utf8.decode(got['settings.json']!)) as Map;
    expect(settings.keys, ['theme']);
    expect(settings.keys.toSet().intersection(kDeviceBoundKeys), isEmpty);
    expect(utf8.decode(got['settings.json']!), isNot(contains('jamFriends')));
    // The temporary copy on the old device is gone once served.
    await Future<void>.delayed(const Duration(milliseconds: 100));
    final root = Directory(p.join(rig.dir.path, 'tmp'));
    expect(!root.existsSync() || root.listSync().isEmpty, isTrue);
  });

  test('files travel in clear with the token; sha256 of the file equals the served one', () async {
    final m = await rig.client.manifest();
    for (final f in m.files) {
      final src = File(p.join(m.folders[f.folder], f.relPath));
      final got = await bytesOf(rig.client.openFile(f.n));
      expect(got, src.readAsBytesSync());
      expect(await rig.client.sha(f.n), sha256.convert(got).toString());
    }
    // A resumed read from a byte.
    expect(utf8.decode(await bytesOf(rig.client.openFile(1, from: 1))), 'bb');
  });

  test('wrong, expired or ended token is refused; unknown n is 404', () async {
    final token = rig.tokens.grant(); // a new move replaces the old token
    expect(await statusOf('/move/${'0' * 48}/file/0'), 403);
    expect(await statusOf('/move/x/file/0'), 403);
    expect(await statusOf('/move/$token/file/99'), 404);
    expect(await statusOf('/move/$token/file/01'), 404);
    expect(await statusOf('/move/$token/file/-1'), 404);
    expect(await statusOf('/move/$token/file/0'), 200);
    rig.clock = rig.clock.add(const Duration(hours: 12, seconds: 1));
    expect(await statusOf('/move/$token/file/0'), 403, reason: 'expires after 12 h');
    final again = rig.tokens.grant();
    rig.server.end();
    expect(await statusOf('/move/$again/file/0'), 403, reason: 'cancel or end of the move');
    expect(await failure(rig.client.manifest()), MoveFailure.refused);
  });

  test('the secure routes are not on the plain port and the file route is not on HTTPS', () async {
    final token = rig.tokens.grant();
    expect(await statusOf('/move/manifest'), 404);
    expect(await statusOf('/move/backup'), 404);
    expect(await statusOf('/move/sha/0'), 404);
    expect(await statusOf('/move/$token/file/0', tls: true), 404);
  });

  test('the old device only reads: database and files are identical after serving', () async {
    String state() => [
          for (final f in rig.dir.listSync(recursive: true).whereType<File>().where((f) => p.extension(f.path) == '.mp3'))
            '${p.relative(f.path, from: rig.dir.path)}:${sha256.convert(f.readAsBytesSync())}',
        ].join('\n');
    Future<String> dbState() async => [
          for (final t in await rig.db.select(rig.db.tracks).get()) t.toJson(),
          for (final f in await rig.db.select(rig.db.folders).get()) f.toJson(),
        ].toString();
    final before = (state(), await dbState());
    final m = await rig.client.manifest();
    await rig.client.downloadBackup(File(p.join(rig.dir.path, 'z.zip')));
    for (final f in m.files) {
      await bytesOf(rig.client.openFile(f.n));
      await rig.client.sha(f.n);
    }
    await rig.client.end();
    expect((state(), await dbState()), before);
  });
}
